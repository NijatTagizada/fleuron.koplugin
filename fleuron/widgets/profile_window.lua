-- Base of the windows that choose or edit a profile: full screen, a title bar with a close button, tabs, and
-- Cancel / Apply under every tab.
-- All tabs work on one draft, made from the profile the book shows when the window opens; the book is not touched
-- until Apply, which saves the draft, closes the window and calls on_apply(profile_id, is_for_all_books). Cancel and
-- the close button drop the draft.
-- A window sets tab_titles, or none for a single screen without tabs, and defines buildTabContent(), from
-- buildTabOptions(); showTitleMenu(), when defined, gives the title bar a menu button. selected_category_id is the
-- category its gallery shows, selected_role what its tabs edit when a profile has more than one (see PreviewGridTab's
-- focus_role).
-- Everything is sized from the current screen and rebuilt when it changes size (window resize, Android rotation).
local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local ActiveChoice = require("fleuron/core/active_choice")
local DraftSaver = require("fleuron/screens/draft_saver")
local GalleryCategory = require("fleuron/core/gallery_category")
local ProfileDraft = require("fleuron/core/profile_draft")
local UiMetrics = require("fleuron/screens/ui_metrics")
local UiTexts = require("fleuron/screens/ui_texts")
local ButtonRow = require("fleuron/widgets/button_row")
local SeparatorLine = require("fleuron/widgets/separator_line")
local TabRow = require("fleuron/widgets/tab_row")
local _ = require("fleuron_i18n").gettext

local ProfileWindow = InputContainer:extend{
    title = nil,
    settings_store = nil,
    on_apply = nil,
    tab_titles = nil,
    selected_tab_index = 1,
    selected_role = nil,
    selected_category_id = GalleryCategory.ALL.id,
    covers_fullscreen = true,
}

function ProfileWindow:init()
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    self:startFromActiveChoice()
    self:buildLayout()
end

-- A new draft of the profile the book shows now, for all books or this book as it was chosen.
function ProfileWindow:startFromActiveChoice()
    local active_profile, is_following_all_books = ActiveChoice.resolve(self.settings_store)
    self.draft = ProfileDraft.new(active_profile)
    self.is_for_all_books = is_following_all_books
end

function ProfileWindow:buildLayout()
    local screen_size = Device.screen:getSize()
    self.dimen = Geom:new{ x = 0, y = 0, w = screen_size.w, h = screen_size.h }
    self.title_bar = TitleBar:new{
        width = screen_size.w,
        fullscreen = true,
        title = self.title,
        left_icon = self.showTitleMenu and "appbar.menu",
        left_icon_tap_callback = function() self:showTitleMenu() end,
        close_callback = function() self:onClose() end,
        show_parent = self,
    }
    self.action_bar = self:buildActionBar()
    self.tab_height = screen_size.h - self.title_bar:getSize().h - self.action_bar:getSize().h
        - 2 * UiMetrics.SEPARATOR_LINE_HEIGHT
    if self.tab_titles then
        self.tab_row = self:buildTabRow()
        self.tab_height = self.tab_height - self.tab_row:getSize().h
    end
    self:buildFrame()
end

function ProfileWindow:buildTabRow()
    return TabRow:new{
        width = self.dimen.w,
        titles = self.tab_titles,
        selected_index = self.selected_tab_index,
        on_choose = function(tab_index)
            self.selected_tab_index = tab_index
            self:redraw()
        end,
        show_parent = self,
    }
end

function ProfileWindow:buildActionBar()
    return ButtonRow:new{
        width = self.dimen.w,
        buttons = {
            { text = UiTexts.CANCEL, callback = function() self:onClose() end },
            { text = _("Apply"), is_preselected = true, callback = function() self:applyDraft() end },
        },
        show_parent = self,
    }
end

-- Options every tab takes, plus the tab's own.
function ProfileWindow:buildTabOptions(tab_options)
    tab_options.width = self.dimen.w
    tab_options.height = self.tab_height
    tab_options.draft = self.draft
    tab_options.focus_role = self.selected_role
    tab_options.on_role_change = function(role) self.selected_role = role end
    tab_options.is_for_all_books = self.is_for_all_books
    tab_options.on_scope_change = function(is_for_all_books) self.is_for_all_books = is_for_all_books end
    tab_options.show_parent = self
    return tab_options
end

-- Options of a gallery tab, which keeps its category while the window is open.
function ProfileWindow:buildGalleryOptions()
    return {
        is_preview_shown = self.settings_store:readIsGalleryPreviewShown(),
        category_id = self.selected_category_id,
        on_category_change = function(category_id) self.selected_category_id = category_id end,
    }
end

function ProfileWindow:buildFrame()
    local parts = VerticalGroup:new{ self.title_bar }
    if self.tab_row then
        table.insert(parts, self.tab_row)
    end
    table.insert(parts, SeparatorLine:new{ width = self.dimen.w })
    table.insert(parts, self:buildTabContent())
    table.insert(parts, SeparatorLine:new{ width = self.dimen.w })
    table.insert(parts, self.action_bar)
    self[1] = FrameContainer:new{
        width = self.dimen.w,
        height = self.dimen.h,
        background = Blitbuffer.COLOR_WHITE,
        bordersize = 0,
        padding = 0,
        parts,
    }
end

function ProfileWindow:redraw()
    self:buildFrame()
    UIManager:setDirty(self, UiMetrics.REFRESH_MODE)
end

-- Returns false so the other windows also adapt to the new size.
function ProfileWindow:onScreenResize()
    self:buildLayout()
    UIManager:setDirty(self, UiMetrics.REFRESH_MODE)
    return false
end

-- Closes before on_apply: applying may re-render the book.
function ProfileWindow:applyDraft()
    DraftSaver.saveDraft(self.settings_store, self.draft, self.is_for_all_books, function(profile_id)
        self:onClose()
        self.on_apply(profile_id, self.is_for_all_books)
    end)
end

function ProfileWindow:onClose()
    UIManager:close(self, UiMetrics.CLOSE_REFRESH_MODE)
    return true
end

return ProfileWindow
