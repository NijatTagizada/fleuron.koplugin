-- Reads and saves Fleuron's settings; holds no rules about what they mean.
--
-- Two places, like KOReader's own style tweaks: the global settings hold the all-books choice, the user's
-- custom profiles and the plugin's preferences; the book's settings hold its own choice and the chapter list found
-- in it, kept so the ornaments are ready before the book is first rendered.
local ValueTypes = require("fleuron/core/value_types")

local SettingsStore = {}
SettingsStore.__index = SettingsStore

local GLOBAL_SETTINGS_KEY = "fleuron"
local BOOK_PROFILE_KEY = "fleuron_profile_id"
local BOOK_CHAPTERS_KEY = "fleuron_chapters"
local BOOK_TOC_SIGNATURE_KEY = "fleuron_toc_signature"

-- global_settings: G_reader_settings; book_settings: the open book's doc_settings.
function SettingsStore.new(global_settings, book_settings)
    return setmetatable({ global_settings = global_settings, book_settings = book_settings }, SettingsStore)
end

-- The global table, or {} when missing or broken.
function SettingsStore:readGlobalState()
    return ValueTypes.readTable(self.global_settings:readSetting(GLOBAL_SETTINGS_KEY)) or {}
end

-- Changes one part of the global table and saves the whole table.
function SettingsStore:updateGlobalState(changeState)
    local global_state = self:readGlobalState()
    changeState(global_state)
    self.global_settings:saveSetting(GLOBAL_SETTINGS_KEY, global_state)
end

-- nil means the user has never chosen.
function SettingsStore:readAllBooksProfileId()
    return self:readGlobalState().all_books_profile_id
end

function SettingsStore:saveAllBooksProfileId(profile_id)
    self:updateGlobalState(function(global_state) global_state.all_books_profile_id = profile_id end)
end

function SettingsStore:readCustomProfiles()
    return ValueTypes.readTable(self:readGlobalState().custom_profiles) or {}
end

function SettingsStore:saveCustomProfiles(custom_profiles)
    self:updateGlobalState(function(global_state) global_state.custom_profiles = custom_profiles end)
end

-- Shown unless the user turned it off; a missing or broken value counts as shown.
function SettingsStore:readIsGalleryPreviewShown()
    return self:readGlobalState().is_gallery_preview_shown ~= false
end

function SettingsStore:saveIsGalleryPreviewShown(is_shown)
    self:updateGlobalState(function(global_state) global_state.is_gallery_preview_shown = is_shown end)
end

-- nil means "same as all books".
function SettingsStore:readBookProfileId()
    return self.book_settings:readSetting(BOOK_PROFILE_KEY)
end

-- nil removes the book's own choice.
function SettingsStore:saveBookProfileId(profile_id)
    if profile_id == nil then
        self.book_settings:delSetting(BOOK_PROFILE_KEY)
    else
        self.book_settings:saveSetting(BOOK_PROFILE_KEY, profile_id)
    end
end

-- List of { start_selector, fragment_index }, or nil when the book has not been scanned yet.
function SettingsStore:readBookChapters()
    return ValueTypes.readTable(self.book_settings:readSetting(BOOK_CHAPTERS_KEY))
end

-- Signature of the TOC the saved chapters were found in; only compared, so a broken value just means "changed".
function SettingsStore:readBookTocSignature()
    return self.book_settings:readSetting(BOOK_TOC_SIGNATURE_KEY)
end

function SettingsStore:saveBookChapters(chapters, toc_signature)
    self.book_settings:saveSetting(BOOK_CHAPTERS_KEY, chapters)
    self.book_settings:saveSetting(BOOK_TOC_SIGNATURE_KEY, toc_signature)
end

return SettingsStore
