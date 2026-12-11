-- Fleuron's settings window: full screen, a title bar with a close button and the Presets · Gallery · Layout tabs.
-- All tabs work on one draft, made from the profile the book shows when the window opens; switching tabs redraws
-- only this window, and the book is not touched until a choice is applied.
-- Everything is sized from the current screen and rebuilt when it changes size (window resize, Android rotation).
local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local ActiveChoice = require("fleuron/active_choice")
local PresetsTab = require("fleuron/presets_tab")
local ProfileCatalog = require("fleuron/profile_catalog")
local ProfileDraft = require("fleuron/profile_draft")
local UiMetrics = require("fleuron/ui_metrics")
local ChoiceRow = require("fleuron/widgets/choice_row")
local _ = require("fleuron_i18n").gettext

local SettingsWindow = InputContainer:extend{
    title = nil,
    settings_store = nil,
    covers_fullscreen = true,
}

local PRESETS_TAB_INDEX = 1
local TAB_TITLES = { _("Presets"), _("Gallery"), _("Layout") }

function SettingsWindow:init()
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    local active_profile, is_following_all_books = ActiveChoice.resolve(self.settings_store)
    self.draft = ProfileDraft.new(active_profile)
    self.is_for_all_books = is_following_all_books
    self.ordered_profiles = ProfileCatalog.collectProfiles(self.settings_store:readCustomProfiles())
    self.selected_tab_index = PRESETS_TAB_INDEX
    self:buildLayout()
end

function SettingsWindow:buildLayout()
    local screen_size = Device.screen:getSize()
    self.dimen = Geom:new{ x = 0, y = 0, w = screen_size.w, h = screen_size.h }
    self.title_bar = TitleBar:new{
        width = screen_size.w,
        fullscreen = true,
        title = self.title,
        close_callback = function() self:onClose() end,
        show_parent = self,
    }
    self.tab_row = ChoiceRow:new{
        width = screen_size.w,
        choice_texts = TAB_TITLES,
        selected_index = self.selected_tab_index,
        style = ChoiceRow.STYLE.TABS,
        on_choose = function(choice_index)
            self.selected_tab_index = choice_index
            self:redraw()
        end,
        show_parent = self,
    }
    self.tab_height = screen_size.h - self.title_bar:getSize().h - self.tab_row:getSize().h
    self:buildFrame()
end

-- The chosen tab's content; tabs that are not built yet stay empty.
function SettingsWindow:buildTabContent()
    if self.selected_tab_index ~= PRESETS_TAB_INDEX then
        return VerticalSpan:new{ width = 0 }
    end
    return PresetsTab:new{
        width = self.dimen.w,
        height = self.tab_height,
        draft = self.draft,
        ordered_profiles = self.ordered_profiles,
        is_for_all_books = self.is_for_all_books,
        on_scope_change = function(is_for_all_books) self.is_for_all_books = is_for_all_books end,
        show_parent = self,
    }
end

function SettingsWindow:buildFrame()
    self[1] = FrameContainer:new{
        width = self.dimen.w,
        height = self.dimen.h,
        background = Blitbuffer.COLOR_WHITE,
        bordersize = 0,
        padding = 0,
        VerticalGroup:new{ self.title_bar, self.tab_row, self:buildTabContent() },
    }
end

function SettingsWindow:redraw()
    self:buildFrame()
    UIManager:setDirty(self, UiMetrics.REFRESH_MODE)
end

-- Returns false so the other windows also adapt to the new size.
function SettingsWindow:onScreenResize()
    self:buildLayout()
    UIManager:setDirty(self, UiMetrics.REFRESH_MODE)
    return false
end

function SettingsWindow:onClose()
    UIManager:close(self, UiMetrics.CLOSE_REFRESH_MODE)
    return true
end

return SettingsWindow
