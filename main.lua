-- Fleuron plugin entry point: wires the modules together for each opened book.
--
-- Flow:
-- - init (before the book's first rendering): build the CSS from the saved chapter list and the active
--   profile, and hook it into the reader's styles, so the ornaments are part of the very first rendering.
-- - ReaderReady (book rendered, TOC readable): if a profile is active and the book has not been scanned,
--   find its chapters once, save them in the book's settings and re-render with the ornaments.
-- - Menu row: opens a submenu; its settings window saves an applied choice and re-renders when the CSS changes.
-- Only reflowable books (EPUB, FB2, ...) are handled; the plugin stays silent for PDFs and other page-based files.
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local AboutDialog = require("fleuron/screens/about_dialog")
local ActiveChoice = require("fleuron/core/active_choice")
local ChapterLocator = require("fleuron/core/chapter_locator")
local MainMenu = require("fleuron/screens/main_menu")
local MenuIcons = require("fleuron/screens/menu_icons")
local ProfileCss = require("fleuron/core/profile_css")
local SettingsStore = require("fleuron/core/settings_store")
local SettingsWindow = require("fleuron/screens/settings_window")
local StyleInjector = require("fleuron/core/style_injector")
local UpdateFlow = require("fleuron/screens/update_flow")
local ValueTypes = require("fleuron/core/value_types")

local Fleuron = WidgetContainer:extend{
    name = "fleuron",
    is_doc_only = true,
}

function Fleuron:init()
    if not self.ui.rolling then
        return
    end
    self.settings_store = SettingsStore.new(G_reader_settings, self.ui.doc_settings)
    self.ornament_css_text = self:buildOrnamentCss(self:findActiveProfile())
    StyleInjector.install(self.ui, function() return self.ornament_css_text end)
    MenuIcons.install()
    self.ui.menu:registerToMainMenu(self)
end

-- Runs on the next tick so the other modules finish handling ReaderReady before a re-render starts.
function Fleuron:onReaderReady()
    if not self.settings_store then
        return
    end
    UIManager:nextTick(function() self:refreshOrnaments() end)
end

-- The active profile for this book, or nil for no ornaments.
function Fleuron:findActiveProfile()
    local profile = ActiveChoice.resolve(self.settings_store)
    return profile
end

-- CSS for the profile and the saved chapters, or nil when there is none.
function Fleuron:buildOrnamentCss(profile)
    local chapters = self.settings_store:readBookChapters()
    if not profile or not chapters then
        return nil
    end
    local css_text = ProfileCss.buildProfileCss(profile, chapters)
    if not ValueTypes.isNonEmptyString(css_text) then
        return nil
    end
    return css_text
end

-- Scans the book if needed and re-renders only when the CSS changed.
function Fleuron:refreshOrnaments()
    local profile = self:findActiveProfile()
    if profile and not self.settings_store:readBookChapters() then
        self.settings_store:saveBookChapters(ChapterLocator.locateChapters(self.ui))
    end
    local css_text = self:buildOrnamentCss(profile)
    if css_text ~= self.ornament_css_text then
        self.ornament_css_text = css_text
        StyleInjector.reapply(self.ui)
    end
end

-- profile_id is a profile id or ProfileResolver.OFF_PROFILE_ID.
function Fleuron:applyChoice(profile_id, is_for_all_books)
    ActiveChoice.save(self.settings_store, profile_id, is_for_all_books)
    self:refreshOrnaments()
end

function Fleuron:addToMainMenu(menu_items)
    menu_items[self.name] = MainMenu.buildMenuItem(self.fullname, {
        resolveActiveChoice = function() return ActiveChoice.resolve(self.settings_store) end,
        openSettingsWindow = function()
            UIManager:show(SettingsWindow:new{
                title = self.fullname,
                settings_store = self.settings_store,
                on_apply = function(profile_id, is_for_all_books) self:applyChoice(profile_id, is_for_all_books) end,
                on_profile_delete = function() self:refreshOrnaments() end,
            })
        end,
        checkForUpdates = function() UpdateFlow.checkForUpdates(self) end,
        openAboutDialog = function() AboutDialog.show(self) end,
    })
end

return Fleuron
