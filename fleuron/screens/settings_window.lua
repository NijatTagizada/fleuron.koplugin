-- Fleuron's settings window: full screen, a title bar with the profile menu and a close button, the
-- Presets · Gallery · Layout tabs and Cancel / Apply under every tab. All tabs work on one draft, made from the profile the book shows when the window
-- opens; the book is not touched until Apply, which saves a changed draft as a custom profile, closes the window
-- and calls on_apply(profile_id, is_for_all_books). Cancel and the close button drop the draft.
-- Deleting a profile from the profile menu calls on_profile_delete() so the book re-renders at once; the draft keeps
-- its choice, or becomes off when its own profile was deleted.
-- Everything is sized from the current screen and rebuilt when it changes size (window resize, Android rotation).
local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local ActiveChoice = require("fleuron/core/active_choice")
local CustomProfiles = require("fleuron/core/custom_profiles")
local GalleryTab = require("fleuron/screens/gallery_tab")
local LayoutMath = require("fleuron/core/layout_math")
local LayoutTab = require("fleuron/screens/layout_tab")
local OrnamentCategories = require("fleuron/core/ornament_categories")
local OrnamentRole = require("fleuron/core/ornament_role")
local PresetsTab = require("fleuron/screens/presets_tab")
local ProfileCatalog = require("fleuron/core/profile_catalog")
local ProfileDraft = require("fleuron/core/profile_draft")
local ProfileMenu = require("fleuron/screens/profile_menu")
local ProfileNameDialog = require("fleuron/screens/profile_name_dialog")
local UiMetrics = require("fleuron/screens/ui_metrics")
local UiTexts = require("fleuron/screens/ui_texts")
local ChoiceRow = require("fleuron/widgets/choice_row")
local ControlButton = require("fleuron/widgets/control_button")
local FilledButton = require("fleuron/widgets/filled_button")
local PopupDialog = require("fleuron/widgets/popup_dialog")
local _ = require("fleuron_i18n").gettext

local SettingsWindow = InputContainer:extend{
    title = nil,
    settings_store = nil,
    on_apply = nil,
    on_profile_delete = nil,
    covers_fullscreen = true,
}

local PRESETS_TAB_INDEX, GALLERY_TAB_INDEX = 1, 2
local TAB_TITLES = { UiTexts.PRESETS, _("Gallery"), _("Layout") }

function SettingsWindow:init()
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    local active_profile, is_following_all_books = ActiveChoice.resolve(self.settings_store)
    self.draft = ProfileDraft.new(active_profile)
    self.is_for_all_books = is_following_all_books
    self:reloadProfiles()
    self.selected_tab_index = PRESETS_TAB_INDEX
    self.selected_role = OrnamentRole.HEADPIECE
    self.selected_category_id = OrnamentCategories.ALL
    self:buildLayout()
end

function SettingsWindow:reloadProfiles()
    self.ordered_profiles, self.profiles_by_id = ProfileCatalog.collectProfiles(self.settings_store:readCustomProfiles())
end

function SettingsWindow:buildLayout()
    local screen_size = Device.screen:getSize()
    self.dimen = Geom:new{ x = 0, y = 0, w = screen_size.w, h = screen_size.h }
    self.title_bar = TitleBar:new{
        width = screen_size.w,
        fullscreen = true,
        title = self.title,
        left_icon = "appbar.menu",
        left_icon_tap_callback = function()
            self:showProfileMenu(self.profiles_by_id[self.draft:getSourceProfileId()])
        end,
        close_callback = function() self:onClose() end,
        show_parent = self,
    }
    self.tab_row = ChoiceRow:new{
        width = screen_size.w,
        height = UiMetrics.TAB_HEIGHT,
        choice_texts = TAB_TITLES,
        selected_index = self.selected_tab_index,
        style = ChoiceRow.STYLE.TABS,
        on_choose = function(choice_index)
            self.selected_tab_index = choice_index
            self:redraw()
        end,
        show_parent = self,
    }
    self.action_bar = self:buildActionBar()
    self.tab_height = screen_size.h - self.title_bar:getSize().h - self.tab_row:getSize().h
        - self.action_bar:getSize().h
    self:buildFrame()
end

function SettingsWindow:buildActionBar()
    local inner_width = self.dimen.w - 2 * UiMetrics.CONTENT_PADDING
    local cancel_width, middle_width, apply_width = unpack(LayoutMath.splitWidth(inner_width, 3, 0))
    return VerticalGroup:new{
        HorizontalGroup:new{
            ControlButton:new{
                text = UiTexts.CANCEL,
                width = cancel_width,
                radius = UiMetrics.BUTTON_RADIUS,
                text_font_bold = false,
                show_parent = self,
                callback = function() self:onClose() end,
            },
            HorizontalSpan:new{ width = middle_width },
            FilledButton:new{
                text = _("Apply"),
                width = apply_width,
                show_parent = self,
                callback = function() self:applyDraft() end,
            },
        },
        VerticalSpan:new{ width = UiMetrics.CONTENT_PADDING },
    }
end

-- Options every tab takes, plus the tab's own.
function SettingsWindow:buildTabOptions(tab_options)
    tab_options.width = self.dimen.w
    tab_options.height = self.tab_height
    tab_options.draft = self.draft
    tab_options.show_parent = self
    return tab_options
end

-- Options of the tabs that edit one role; they share the chosen role.
function SettingsWindow:buildRoleTabOptions()
    return self:buildTabOptions{
        focus_role = self.selected_role,
        on_role_change = function(role) self.selected_role = role end,
    }
end

function SettingsWindow:buildTabContent()
    if self.selected_tab_index == PRESETS_TAB_INDEX then
        return PresetsTab:new(self:buildTabOptions{
            ordered_profiles = self.ordered_profiles,
            is_for_all_books = self.is_for_all_books,
            on_scope_change = function(is_for_all_books) self.is_for_all_books = is_for_all_books end,
            on_profile_hold = function(profile) self:showProfileMenu(profile) end,
        })
    end
    if self.selected_tab_index == GALLERY_TAB_INDEX then
        local gallery_options = self:buildRoleTabOptions()
        gallery_options.is_preview_shown = self.settings_store:readIsGalleryPreviewShown()
        gallery_options.category_id = self.selected_category_id
        gallery_options.on_category_change = function(category_id) self.selected_category_id = category_id end
        return GalleryTab:new(gallery_options)
    end
    return LayoutTab:new(self:buildRoleTabOptions())
end

function SettingsWindow:buildFrame()
    self[1] = FrameContainer:new{
        width = self.dimen.w,
        height = self.dimen.h,
        background = Blitbuffer.COLOR_WHITE,
        bordersize = 0,
        padding = 0,
        VerticalGroup:new{ self.title_bar, self.tab_row, self:buildTabContent(), self.action_bar },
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

-- profile nil means off.
function SettingsWindow:showProfileMenu(profile)
    local function showChangedProfiles()
        self:reloadProfiles()
        self:redraw()
    end
    ProfileMenu.show(self.settings_store, profile, showChangedProfiles, function()
        self.on_profile_delete()
        if profile.id == self.draft:getSourceProfileId() then
            self.draft:chooseProfile(nil)
        end
        showChangedProfiles()
    end)
end

-- Closes first: applying may re-render the book.
function SettingsWindow:applyProfile(profile_id)
    self:onClose()
    self.on_apply(profile_id, self.is_for_all_books)
end

-- A changed custom profile is saved over itself; a changed built-in preset or off becomes a new custom profile
-- under a name the user gives. A changed draft without any ornament is not saved.
function SettingsWindow:applyDraft()
    local profile_id = self.draft:getSourceProfileId()
    if not self.draft:isModified() then
        self:applyProfile(profile_id)
    elseif not self.draft:hasOrnament() then
        UIManager:show(PopupDialog:new{
            title = _("Select at least one ornament."),
            button_rows = { { { text = UiTexts.OK } } },
        })
    elseif CustomProfiles.saveOrnaments(self.settings_store, profile_id, self.draft:copyOrnaments()) then
        self:applyProfile(profile_id)
    else
        ProfileNameDialog.show(_("Save as profile"), "", function(name)
            self:applyProfile(CustomProfiles.saveNewProfile(self.settings_store, name, self.draft:copyOrnaments()))
        end)
    end
end

function SettingsWindow:onClose()
    UIManager:close(self, UiMetrics.CLOSE_REFRESH_MODE)
    return true
end

return SettingsWindow
