local _,module=...
local W=module.core
if not W then return end
local O = {available={}}
W.orders = O

local function number(text,low,high)
    if type(text)~="string" or #text>8 or not text:match("^%d+$") then return end
    local value=tonumber(text)
    if value>=low and value<=high then return value end
end

local function changed(message)
    O.dirty=true
    if message then
        O.message=message
        W.notice(message)
    end
end

local function inviteBuyer(name)
    if WyftDB.display.manualOrders then return "Invite manually: /invite "..name end
    if (UnitInParty and UnitInParty(name)) or (UnitInRaid and UnitInRaid(name)) then
        return name.." is already in your group."
    end
    local invite=C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit
    if invite and not InCombatLockdown() then
        local ok,result=pcall(invite,name)
        if ok and result~=false then return "Party invite requested for "..name.."." end
    end
    return "Invite manually: /invite "..name
end

-- The buyer owns one immutable listing. A claim has a second, private ID.
-- Reopening always issues a new listing ID, invalidating late claim replies.
function W.initOrders(send,key,token,identifier,valid,faction)
    local cooldown={}
    local function record(row,status)
        local history=WyftDB.orderHistory
        table.insert(history,1,{spell=row.spell,crafts=row.crafts,fee=row.fee,peer=row.peer,
            role=row==O.mine and "Buyer" or "Crafter",status=status,at=time()})
        if #history>50 then table.remove(history) end
    end
    function O.isAvailable(row)
        return row and O.available[key(row.owner)]==row and row.expires>GetTime() and not W.avoided(row.owner)
    end
    local function advertise(row)
        local now=GetTime()
        local ttl=math.ceil(row.untilTime-now)
        local ok=ttl>0 and send(nil,"JO",faction,row.id,row.spell,row.crafts,row.fee,row.mode,ttl,row.place,row.note)
        row.nextAd=now+(ok and 25 or 10)
        return ok
    end
    local function withdraw(row)
        send(nil,"JX",faction,row.id)
    end
    local function signal(row,kind)
        return send(row.peer,kind..(row==O.mine and "B" or "C"),row.id,row.nonce)
    end
    function O.post(draft)
        if O.mine then return nil,"Finish or cancel your active order first." end
        local row={}
        for k,v in pairs(draft) do row[k]=v end
        row.id=token()
        row.untilTime=GetTime()+row.minutes*60
        row.state="Open"
        if not advertise(row) then return nil,"Could not post. Check your channel and retry." end
        O.mine=row
        WyftDB.orderDraft=draft
        changed("Work order posted.")
        return true
    end
    function O.claim(row)
        if O.claimed then return changed("Finish or release your current claim first.") end
        if not O.isAvailable(row) then
            return changed("That order is no longer available.")
        end
        if W.recipeKnown(row.spell)==false then return changed("Your profession book shows this recipe as unlearned.") end
        local claim={}
        for k,v in pairs(row) do claim[k]=v end
        claim.nonce,claim.peer,claim.state=token(),row.owner,"Pending"
        claim.timeout=GetTime()+15
        if not signal(claim,"JC") then return changed("Claim could not be sent.") end
        O.claimed=claim
        changed("Waiting for "..row.owner.." to confirm your claim.")
    end
    function O.cancel(expired)
        local row=O.mine
        if not row then return end
        if row.peer then signal(row,"JX") end
        withdraw(row)
        record(row,expired and "Expired" or "Cancelled")
        O.mine=nil
        changed(expired and "Order expired." or "Order cancelled. Resume the draft to post again.")
    end
    function O.release(timeout)
        if not O.claimed then return end
        signal(O.claimed,"JR")
        if O.claimed.state=="Claimed" then record(O.claimed,timeout and "Timed out" or "Released") end
        O.claimed=nil
        changed(timeout and "Claim timed out. Confirm with the customer." or "Claim released.")
    end
    local function pause(row)
        record(row,"Paused")
        W.customerAlert(false,true)
        row.state,row.peer,row.nonce,row.done,row.otherDone="Paused",nil,nil,nil,nil
        changed("Claim ended. Check with the crafter before reopening.")
    end
    function O.reopen()
        local row=O.mine
        if not row or row.state~="Paused" then return end
        row.id=token()
        row.untilTime=GetTime()+row.minutes*60
        if not advertise(row) then return changed("Could not reopen. Check your channel.") end
        row.state="Open"
        changed("Work order reopened.")
    end
    local function finish(row)
        if not row.done or not row.otherDone then return end
        signal(row,"JF")
        record(row,"Completed")
        if row==O.mine then O.mine=nil else O.claimed=nil end
        changed("Both players marked the work order complete.")
    end
    function O.complete(row)
        if not row or (row~=O.mine and row~=O.claimed) or row.state~="Claimed" then return end
        if not signal(row,"JF") then return changed("Could not confirm. Try again.") end
        row.done=true
        changed("Waiting for the other player to confirm completion.")
        finish(row)
    end
    local function available(sender,kind,side,id,spell,count,fee,mode,ttl,place,note,extra)
        if side~=faction or not identifier(id) or extra then return end
        local from=key(sender)
        local old=O.available[from]
        if kind=="JX" then
            if not spell and old and old.id==id then O.available[from]=nil;changed() end
            return
        end
        if kind~="JO" or W.avoided(sender) then return end
        spell=number(spell,1,99999999)
        count=number(count,1,99)
        fee=number(fee,0,9999999)
        mode=number(mode,1,#W.materialOptions)
        ttl=number(ttl,1,3600)
        if not W.recipes[spell] or not count or not fee or not mode or not ttl
            or not valid(place,48) or not place:find("%S") or not valid(note,64) then return end
        local now=GetTime()
        local expires=now+math.min(75,ttl)
        if old and old.id==id then
            old.expires=expires
            return
        end
        O.available[from]={id=id,owner=sender,spell=spell,crafts=count,fee=fee,mode=mode,place=place,
            note=note,expires=expires,untilTime=now+ttl,seen=now}
        changed()
    end
    function O.receive(sender,route,kind,id,nonce,...)
        if not W.recipes then return end
        if route=="CHANNEL" then return available(sender,kind,id,nonce,...) end
        if not identifier(id) or not identifier(nonce) or select("#",...)~=0 then return end
        local role=kind:sub(-1)
        if role~="B" and role~="C" then return end
        kind=kind:sub(1,-2)
        local now,from=GetTime(),key(sender)
        local mine,claim=O.mine,O.claimed
        if kind=="JC" and role=="C" then
            if mine and mine.id==id and mine.state=="Open" and mine.untilTime>now and not W.avoided(sender) then
                mine.peer,mine.nonce=sender,nonce
                if not signal(mine,"JA") then mine.peer,mine.nonce=nil,nil;return end
                mine.state,mine.timeout,mine.ping="Claimed",now+75,now+20
                withdraw(mine)
                W.customerAlert(false,true)
                changed(sender.." claimed your order.")
            elseif (cooldown[from] or 0)<=now then
                cooldown[from]=now+2
                if mine and mine.peer and key(mine.peer)==from and mine.id==id and mine.nonce==nonce then
                    signal(mine,"JA")
                else send(sender,"JDB",id,nonce) end
            end
            return
        end
        local function same(row)
            return row and row.peer and key(row.peer)==from and row.id==id and row.nonce==nonce
        end
        local row=role=="C" and same(mine) and mine or role=="B" and same(claim) and claim
        if not row or row.timeout<=now then return end
        if kind=="JA" and row==claim and row.state=="Pending" then
            row.state,row.timeout,row.ping="Claimed",now+75,now+20
            if O.available[from] and O.available[from].id==id then O.available[from]=nil end
            W.customerAlert(false,true)
            changed("Claim confirmed. "..inviteBuyer(row.peer))
        elseif row==claim and (kind=="JX" or (kind=="JD" and row.state=="Pending")) then
            if row.state=="Claimed" then record(row,"Cancelled") end
            O.claimed=nil
            changed("Order cancelled or already claimed.")
        elseif kind=="JR" and row==mine then pause(row)
        elseif row.state=="Claimed" and (kind=="JH" or kind=="JF") then
            row.timeout=now+75
            if kind=="JF" and not row.otherDone then
                row.otherDone=true
                W.customerAlert(false,true)
                changed(sender.." marked the order complete.")
                finish(row)
            end
        end
    end
    function O.tick(now)
        for k,t in pairs(cooldown) do if t<=now then cooldown[k]=nil end end
        for k,row in pairs(O.available) do
            if row.expires<=now then O.available[k]=nil;changed() end
        end
        local mine=O.mine
        if mine and mine.state=="Open" then
            if now>=mine.untilTime then O.cancel(true)
            elseif now>=mine.nextAd then advertise(mine) end
        end
        local function check(row)
            if not row or not row.peer then return end
            if now>=row.timeout then
                if row==mine then pause(row)
                else O.release(true) end
            elseif row.state=="Claimed" and now>=row.ping then
                signal(row,row.done and "JF" or "JH")
                row.ping=now+20
            end
        end
        check(mine)
        check(O.claimed)
    end
end
