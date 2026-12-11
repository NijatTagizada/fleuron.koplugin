-- Fleuron plugin entry point: wires the modules together for each opened book.
--
-- Flow:
-- - init (before the book's first rendering): build the CSS from the saved chapter list and the active
--   profile, and hook it into the reader's styles, so the ornaments are part of the very first rendering.
-- - ReaderReady (book rendered, TOC readable): if a profile is active and the book has not been scanned,
--   find its chapters once, save them in the book's settings and re-render with the ornaments.
-- - Menu row: opens the settings window; a choice made there is saved and re-renders when the CSS changes.
-- Only reflowable books (EPUB, FB2, ...) are handled; the plugin stays silent for PDFs and other page-based files.
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local BuiltinProfiles = require("fleuron/builtin_profiles")
local ChapterLocator = require("fleuron/chapter_locator")
local MainMenu = require("fleuron/main_menu")
local ProfileCatalog = require("fleuron/profile_catalog")
local ProfileCss = require("fleuron/profile_css")
local ProfileResolver = require("fleuron/profile_resolver")
local SettingsStore = require("fleuron/settings_store")
local SettingsWindow = require("fleuron/settings_window")
local StyleInjector = require("fleuron/style_injector")
local ValueTypes = require("fleuron/value_types")

local Fleuron = WidgetContainer:extend{
    name = "fleuron",
    is_doc_only = true,
}

function Fleuron:init()
    if not self.ui.rolling then
        return
    end
    self.settings_store = SettingsStore.new(G_reader_settings, self.ui.doc_settings)
    self.ornament_css_text = self:buildOrnamentCss()
    StyleInjector.install(self.ui, function() return self.ornament_css_text end)
    self.ui.menu:registerToMainMenu(self)
end

-- Runs on the next tick so the other modules finish handling ReaderReady before a re-render starts.
function Fleuron:onReaderReady()
    if not self.settings_store then
        return
    end
    UIManager:nextTick(function() self:refreshOrnaments() end)
end

-- Returns ordered_profiles, profiles_by_id: built-in presets and the user's profiles.
function Fleuron:collectProfiles()
    return ProfileCatalog.collectProfiles(self.settings_store:readCustomProfiles())
end

-- The active profile for this book, or nil for no ornaments.
function Fleuron:findActiveProfile()
    local _ordered_profiles, profiles_by_id = self:collectProfiles()
    return ProfileResolver.resolveActiveProfile({
        book_profile_id = self.settings_store:readBookProfileId(),
        all_books_profile_id = self.settings_store:readAllBooksProfileId(),
        profiles_by_id = profiles_by_id,
        default_profile_id = BuiltinProfiles.DEFAULT_PROFILE_ID,
    })
end

-- CSS for the current choice and the saved chapters, or nil when there is none.
function Fleuron:buildOrnamentCss()
    local profile = self:findActiveProfile()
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
    if self:findActiveProfile() and not self.settings_store:readBookChapters() then
        self.settings_store:saveBookChapters(ChapterLocator.locateChapters(self.ui))
    end
    local css_text = self:buildOrnamentCss()
    if css_text ~= self.ornament_css_text then
        self.ornament_css_text = css_text
        StyleInjector.reapply(self.ui)
    end
end

function Fleuron:chooseAllBooksProfile(profile_id)
    self.settings_store:saveAllBooksProfileId(profile_id)
    self:refreshOrnaments()
end

-- nil makes the book follow the all-books choice again.
function Fleuron:chooseBookProfile(profile_id)
    self.settings_store:saveBookProfileId(profile_id)
    self:refreshOrnaments()
end

function Fleuron:addToMainMenu(menu_items)
    menu_items[self.name] = MainMenu.buildMenuItem(self.fullname, {
        collectProfiles = function() return self:collectProfiles() end,
        readAllBooksProfileId = function() return self.settings_store:readAllBooksProfileId() end,
        readBookProfileId = function() return self.settings_store:readBookProfileId() end,
        openSettingsWindow = function() UIManager:show(SettingsWindow:new{ title = self.fullname }) end,
    })
end

return Fleuron
