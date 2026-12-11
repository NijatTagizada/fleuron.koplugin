-- Fleuron's settings window: full screen, a title bar with a close button and the Presets · Gallery · Layout tabs.
-- Switching tabs redraws only this window ("ui" refresh); the book is not touched until a choice is applied.
local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local TabBar = require("fleuron/widgets/tab_bar")
local _ = require("fleuron_i18n").gettext

local SettingsWindow = InputContainer:extend{
    title = nil,
    covers_fullscreen = true,
}

local TAB_TITLES = { _("Presets"), _("Gallery"), _("Layout") }

function SettingsWindow:init()
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    local screen_size = Device.screen:getSize()
    self.dimen = Geom:new{ x = 0, y = 0, w = screen_size.w, h = screen_size.h }
    self.title_bar = TitleBar:new{
        width = screen_size.w,
        fullscreen = true,
        title = self.title,
        close_callback = function() self:onClose() end,
        show_parent = self,
    }
    self.tab_bar = TabBar:new{
        width = screen_size.w,
        tab_titles = TAB_TITLES,
        on_select_tab = function() self:redraw() end,
        show_parent = self,
    }
    self:buildFrame()
end

function SettingsWindow:buildFrame()
    self[1] = FrameContainer:new{
        width = self.dimen.w,
        height = self.dimen.h,
        background = Blitbuffer.COLOR_WHITE,
        bordersize = 0,
        padding = 0,
        VerticalGroup:new{ self.title_bar, self.tab_bar },
    }
end

function SettingsWindow:redraw()
    self:buildFrame()
    UIManager:setDirty(self, "ui")
end

function SettingsWindow:onClose()
    UIManager:close(self, "ui")
    return true
end

return SettingsWindow
