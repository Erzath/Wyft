local _,W=...
local R={}
W.reviews=R
local clock=GetServerTime or time
local lifetime=30*86400
local outcomes={
    buyer={"No outcome","Paid","Unpaid","Partial","No-show","Excellent"},
    seller={"No outcome","Delivered","Not delivered","Wrong destination","Price changed","Excellent"},
}
R.outcomes=outcomes

function W.whisperPlayer(name)
    local tell=ChatFrameUtil and ChatFrameUtil.SendTell or ChatFrame_SendTell
    if not tell or not pcall(tell,name) then W.notice("Whisper with /w "..name.." followed by your message.") end
end

function W.reviewTooltip(name,role)
    if not R.summary then return end
    local text,issues=R.summary(name,role)
    GameTooltip:AddLine("Public "..role.." reviews: "..text,0.5,0.9,1)
    if issues>0 then GameTooltip:AddLine(issues..(role=="buyer" and " unpaid" or " non-delivery").." reports (unverified)",1,0.6,0.3) end
    local pref=W.preference(name)
    if pref and pref.note then GameTooltip:AddLine("Private: "..pref.note,1,1,1,true) end
end

-- One current opinion per sender, subject and role. Never accept relayed
-- scores, free-form reasons, claimed author names or aggregate totals.
function W.initReviews(send,key,sameRealm,me,scope)
    local db=WyftDB.reviews
    if not db or db.scope~=scope then
        db={scope=scope,votes={}}
        WyftDB.reviews=db
    end
    local votes=db.votes
    local count,cap=0,1500
    local cooldown,pending,totals={},{},{}
    local function adjust(v,sign)
        if v.stars==0 then return end
        local id=v.role.."|"..v.subject
        local t=totals[id] or {n=0,sum=0,issues=0}
        t.n,t.sum=t.n+sign,t.sum+sign*v.stars
        if v.reason==3 then t.issues=t.issues+sign end
        totals[id]=t.n>0 and t or nil
    end
    local expires
    local function prune()
        count,totals,expires=0,{},math.huge
        for id,v in pairs(votes) do
            if v.at<=clock()-lifetime then votes[id]=nil else
                count=count+1
                adjust(v,1)
                expires=math.min(expires,v.at+lifetime)
            end
        end
    end
    prune()
    function R.tick()
        if clock()>=expires then prune();W.dirty=true;if R.refresh then R.refresh() end end
    end
    local function idFor(name,role,author)
        return role.."|"..key(name).."|"..author
    end
    local function store(name,role,author,stars,reason,at)
        local id=idFor(name,role,author)
        local old=votes[id]
        if old and old.at>=at then return end
        if old then adjust(old,-1) else
            if count>=cap then
                local oldest
                for k,v in pairs(votes) do
                    if v.author~=me and (not oldest or v.at<votes[oldest].at) then oldest=k end
                end
                if not oldest then return end
                adjust(votes[oldest],-1)
                votes[oldest]=nil
            else count=count+1 end
        end
        votes[id]={subject=key(name),author=author,role=role,stars=stars,reason=reason,at=at}
        expires=math.min(expires,at+lifetime)
        adjust(votes[id],1)
        W.profileDirty=true
        if R.refresh then R.refresh() end
    end
    function R.mine(name,role)
        local v=votes[idFor(name,role,me)]
        if v and v.at>clock()-lifetime then return v end
    end
    function R.summary(name,role)
        local t=totals[role.."|"..key(name)]
        if not t then return "No reviews",0,0 end
        return string.format("%.1f/5 (%d)",t.sum/t.n,t.n),t.issues,t.n
    end
    local function allowed(name)
        return name and #name<=100 and name:match("^[%a\128-\255][%a\128-\255%-%s]*$") and not name:find("%c") and sameRealm(name)
    end
    function R.eligible(name,role)
        for _,row in ipairs(WyftDB.history) do
            if row.reviewable and key(row.name)==key(name) and row.at>time()-lifetime
                and (row.role=="Provider" and "buyer" or "seller")==role then return true end
        end
        return false
    end
    function R.publish(name,role,stars,reason)
        if not allowed(name) or key(name)==me or not outcomes[role] or not outcomes[role][reason]
            or stars<0 or stars>5 or stars%1~=0 then return end
        local old=R.mine(name,role)
        if stars==0 then
            if not old or old.stars==0 then return end
            reason=1
        elseif not R.eligible(name,role) then
            return false,"Complete a Wyft travel booking with an invite first."
        end
        local at=clock()
        if old and at<=old.at then return false,"Wait a second before updating your review." end
        if not send(nil,"Y",name,role,stars,reason,at) then return false,"Channel unavailable. Try again." end
        store(name,role,me,stars,reason,at)
        return true,stars==0 and "Withdrawal sent." or "Review sent to Wyft players."
    end
    local nextQuery,nextReply=0,0
    function R.query(name,role)
        local now=GetTime()
        if not allowed(name) or not outcomes[role] or now<nextQuery then return false end
        if not send(nil,"YQ",name,role) then return false end
        nextQuery=now+10
        pending={subject=key(name),role=role,untilTime=now+8}
        return true
    end
    function R.receive(sender,route,kind,name,role,stars,reason,at,extra)
        if not allowed(name) or not outcomes[role] or extra or not allowed(sender) then return end
        local author,now=key(sender),GetTime()
        if kind=="YQ" then
            if stars or now<nextReply or W.avoided(sender) then return end
            local v=R.mine(name,role)
            if v then
                nextReply=now+2
                send(sender,"Y",name,role,v.stars,v.reason,v.at)
            end
            return
        end
        if author==key(name) or (route=="WHISPER" and (pending.subject~=key(name) or pending.role~=role or now>pending.untilTime)) then return end
        if not (stars and stars:match("^[0-5]$") and reason and reason:match("^[1-6]$") and at and #at==10 and at:match("^%d+$")) then return end
        at=tonumber(at)
        if at<=clock()-lifetime or at>clock()+60 then return end
        local bucket=math.floor(now/10)
        if cooldown.bucket~=bucket then cooldown={bucket=bucket} end
        if (cooldown[author] or 0)>=6 then return end
        cooldown[author]=(cooldown[author] or 0)+1
        store(name,role,author,tonumber(stars),tonumber(reason),at)
    end
end
