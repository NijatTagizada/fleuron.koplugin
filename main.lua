-- Fleuron plugin entry point: wires the modules together for each opened book.
--
-- Flow:
-- - init (before the book's first rendering): build the CSS from the saved chapter list and the active
--   profile, and hook it into the reader's styles, so the ornaments are part of the very first rendering.
-- - ReaderReady (book rendered, TOC readable) and TocReset (custom TOC edited, book re-rendered): if a profile with
--   a headpiece or tailpiece is active and the book was never scanned or its TOC changed since, find its chapters,
--   save them in the book's settings and re-render with the ornaments.
-- - Menu row: opens a submenu; its Ornaments, Frame, Corners and Profiles windows save an applied choice; the book is
--   re-rendered when the CSS changes and gets the profile's page frame or corners.
-- - Gesture actions: open the Ornaments, Frame, Corners or Profiles window from a gesture, a hotkey or a KOReader
--   profile.
-- - Night mode with "Invert Images" on uses night versions of the ornament images; when either changes, the CSS is
--   rebuilt. "Invert Images" sends no event to plugins (ReaderTypeset handles it), only the UpdatePos after it.
-- Only reflowable books (EPUB, FB2, ...) are handled; the plugin stays silent for PDFs and other page-based files.
local Dispatcher = require("dispatcher")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Screen = require("device").screen
local AboutDialog = require("fleuron/screens/about_dialog")
local ActiveChoice = require("fleuron/core/active_choice")
local ChapterLocator = require("fleuron/core/chapter_locator")
local CornersWindow = require("fleuron/screens/corners_window")
local CustomOrnamentFolder = require("fleuron/core/custom_ornament_folder")
local FrameWindow = require("fleuron/screens/frame_window")
local MainMenu = require("fleuron/screens/main_menu")
local MenuIcons = require("fleuron/screens/menu_icons")
local PageDecoration = require("fleuron/widgets/page_decoration")
local ProfileCss = require("fleuron/core/profile_css")
local ProfilesWindow = require("fleuron/screens/profiles_window")
local SettingsStore = require("fleuron/core/settings_store")
local OrnamentsWindow = require("fleuron/screens/ornaments_window")
local StyleInjector = require("fleuron/core/style_injector")
local UiTexts = require("fleuron/screens/ui_texts")
local UpdateFlow = require("fleuron/screens/update_flow")
local ValueTypes = require("fleuron/core/value_types")
local T = require("ffi/util").template

local Fleuron = WidgetContainer:extend{
    name = "fleuron",
    is_doc_only = true,
}

-- Users' gestures are saved with the action_id, so it never changes. KOReader runs the action only in reflowable books,
-- because it is also a "rolling" one.
function Fleuron:registerWindowAction(action_id, event_name, window_name)
    Dispatcher:registerAction(action_id, {
        category = "none",
        event = event_name,
        title = T(UiTexts.NAME_WITH_DETAIL, self.fullname, window_name),
        general = true,
        rolling = true,
    })
end

function Fleuron:init()
    self:registerWindowAction("fleuron_settings", "ShowFleuronOrnaments", UiTexts.ORNAMENTS)
    self:registerWindowAction("fleuron_frame", "ShowFleuronFrame", UiTexts.FRAME)
    self:registerWindowAction("fleuron_corners", "ShowFleuronCorners", UiTexts.CORNERS)
    self:registerWindowAction("fleuron_profiles", "ShowFleuronProfiles", UiTexts.PROFILES)
    if not self.ui.rolling then
        return
    end
    self.settings_store = SettingsStore.new(G_reader_settings, self.ui.doc_settings)
    local profile = self:findActiveProfile()
    self.ornament_css_text = self:buildOrnamentCss(profile)
    StyleInjector.install(self.ui, function() return self:readOrnamentCss() end)
    MenuIcons.install()
    CustomOrnamentFolder.ORNAMENTS:createFolder()
    CustomOrnamentFolder.CORNERS:createFolder()
    self.ui.menu:registerToMainMenu(self)
    self.page_decoration = PageDecoration:new{}
    self.page_decoration:setProfile(profile)
    self.ui.view:registerViewModule("fleuron_page_decoration", self.page_decoration)
end

function Fleuron:onCloseDocument()
    if self.page_decoration then
        self.page_decoration:free()
    end
end

-- Runs on the next tick so the other modules finish handling the event before a re-render starts.
function Fleuron:scheduleCall(method)
    if not self.settings_store then
        return
    end
    UIManager:nextTick(function() method(self) end)
end

function Fleuron:scheduleRefresh()
    self:scheduleCall(self.refreshOrnaments)
end

function Fleuron:scheduleNightRefresh()
    self:scheduleCall(self.refreshNightOrnaments)
end

Fleuron.onReaderReady = Fleuron.scheduleRefresh
Fleuron.onTocReset = Fleuron.scheduleRefresh
Fleuron.onToggleNightMode = Fleuron.scheduleNightRefresh
Fleuron.onSetNightMode = Fleuron.scheduleNightRefresh
Fleuron.onUpdatePos = Fleuron.scheduleNightRefresh

-- True when crengine pre-inverts the book's images: night mode with "Invert Images" on.
function Fleuron:isInvertingImages()
    return Screen.night_mode and self.ui.document.configurable.nightmode_images == 1
end

-- The book's settings ("Invert Images") load after init, so the CSS built there may use the wrong images;
-- it is rebuilt when KOReader asks for it. Otherwise ReaderReady would re-render, KOReader would reload the book
-- and init would start the same loop again.
function Fleuron:readOrnamentCss()
    if self:isInvertingImages() ~= self.is_inverting_images then
        self.ornament_css_text = self:buildOrnamentCss(self:findActiveProfile())
    end
    return self.ornament_css_text
end

-- The active profile for this book, or nil for no ornaments.
function Fleuron:findActiveProfile()
    local profile = ActiveChoice.resolve(self.settings_store)
    return profile
end

-- CSS for the profile and the saved chapters, or nil when there is none.
function Fleuron:buildOrnamentCss(profile)
    self.is_inverting_images = self:isInvertingImages()
    local chapters = self.settings_store:readBookChapters()
    if not profile or not chapters then
        return nil
    end
    local css_text = ProfileCss.buildProfileCss(profile, chapters, self.is_inverting_images)
    if not ValueTypes.isNonEmptyString(css_text) then
        return nil
    end
    return css_text
end

-- Finds the chapters when the book was never scanned or its TOC changed since.
function Fleuron:locateChaptersIfTocChanged()
    local toc_signature = ChapterLocator.readTocSignature(self.ui)
    if self.settings_store:readBookChapters() and self.settings_store:readBookTocSignature() == toc_signature then
        return
    end
    self.settings_store:saveBookChapters(ChapterLocator.locateChapters(self.ui), toc_signature)
end

-- Re-renders only when the CSS changed.
function Fleuron:applyOrnamentCss(profile)
    local css_text = self:buildOrnamentCss(profile)
    if css_text ~= self.ornament_css_text then
        self.ornament_css_text = css_text
        StyleInjector.reapply(self.ui)
    end
end

-- Scans the book if needed and re-renders only when the CSS changed.
function Fleuron:refreshOrnaments()
    local profile = self:findActiveProfile()
    if profile and ProfileCss.needsChapters(profile) then
        self:locateChaptersIfTocChanged()
    end
    self:applyOrnamentCss(profile)
end

-- The book is painted again anyway when the window that changed the choice closes, so a new frame or corner shows
-- without a re-render.
function Fleuron:showActiveProfile()
    self.page_decoration:setProfile(self:findActiveProfile())
    self:refreshOrnaments()
end

function Fleuron:refreshNightOrnaments()
    if self:isInvertingImages() ~= self.is_inverting_images then
        self:applyOrnamentCss(self:findActiveProfile())
    end
end

-- profile_id is a profile id or ProfileResolver.OFF_PROFILE_ID.
function Fleuron:applyChoice(profile_id, is_for_all_books)
    ActiveChoice.save(self.settings_store, profile_id, is_for_all_books)
    self:showActiveProfile()
end

-- window_options: the window's own options. Returns true, so a gesture's event stops here.
function Fleuron:showProfileWindow(window_class, window_options)
    window_options.settings_store = self.settings_store
    window_options.on_apply = function(profile_id, is_for_all_books) self:applyChoice(profile_id, is_for_all_books) end
    UIManager:show(window_class:new(window_options))
    return true
end

function Fleuron:openProfilesWindow()
    return self:showProfileWindow(ProfilesWindow, {
        title = UiTexts.PROFILES,
        on_profile_delete = function() self:showActiveProfile() end,
    })
end

function Fleuron:openOrnamentsWindow()
    return self:showProfileWindow(OrnamentsWindow, { title = UiTexts.ORNAMENTS })
end

function Fleuron:openFrameWindow()
    return self:showProfileWindow(FrameWindow, { title = UiTexts.FRAME })
end

function Fleuron:openCornersWindow()
    return self:showProfileWindow(CornersWindow, { title = UiTexts.CORNERS })
end

Fleuron.onShowFleuronOrnaments = Fleuron.openOrnamentsWindow
Fleuron.onShowFleuronFrame = Fleuron.openFrameWindow
Fleuron.onShowFleuronCorners = Fleuron.openCornersWindow
Fleuron.onShowFleuronProfiles = Fleuron.openProfilesWindow

function Fleuron:addToMainMenu(menu_items)
    menu_items[self.name] = MainMenu.buildMenuItem(self.fullname, {
        resolveActiveChoice = function() return ActiveChoice.resolve(self.settings_store) end,
        openProfilesWindow = function() self:openProfilesWindow() end,
        openOrnamentsWindow = function() self:openOrnamentsWindow() end,
        openFrameWindow = function() self:openFrameWindow() end,
        openCornersWindow = function() self:openCornersWindow() end,
        isGalleryPreviewShown = function() return self.settings_store:readIsGalleryPreviewShown() end,
        saveIsGalleryPreviewShown = function(is_shown) self.settings_store:saveIsGalleryPreviewShown(is_shown) end,
        checkForUpdates = function() UpdateFlow.checkForUpdates(self) end,
        openAboutDialog = function() AboutDialog.show(self) end,
    })
end

return Fleuron
