UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.hook = UnwrittenChroniclesDev.hook or {}

if not UnwrittenChroniclesDev.hook.ISEquippedItemInitialise then
    UnwrittenChroniclesDev.hook.ISEquippedItemInitialise = ISEquippedItem.initialise

    function ISEquippedItem:initialise()
        UnwrittenChroniclesDev.hook.ISEquippedItemInitialise(self)

        self.clientIconOn = getTexture("media/ui/Client_Icon_On.png")
        self.clientIconOff = getTexture("media/ui/Client_Icon_Off.png")
        self.adminIconOn = getTexture("media/ui/Admin_Icon_On.png")
        self.adminIconOff = getTexture("media/ui/Admin_Icon.png")

        local arfBtn = self.arfBtn
        if not arfBtn then
            return
        end

        local removedY = arfBtn:getY()
        local removedHeight = arfBtn:getHeight() + 15

        self:removeChild(arfBtn)
        if self.mouseOverList then
            for index = #self.mouseOverList, 1, -1 do
                if self.mouseOverList[index].object == arfBtn then
                    table.remove(self.mouseOverList, index)
                end
            end
        end

        for _, child in ipairs(self.childrenInOrder or {}) do
            if child:getY() > removedY then
                child:setY(child:getY() - removedHeight)
            end
        end
        self:setHeight(math.max(0, self:getHeight() - removedHeight))
        self.arfBtn = nil
    end
end
