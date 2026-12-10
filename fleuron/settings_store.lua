-- Reads and saves Fleuron's settings; holds no rules about what they mean.
--
-- Two places, like KOReader's own style tweaks:
-- - global (G_reader_settings["fleuron"]): the all-books profile choice and the user's custom profiles
-- - per book (the book's doc_settings): this book's profile choice ("fleuron_profile_id") and the chapter list
--   found in it ("fleuron_chapters"), kept so the ornaments are ready before the book is first rendered
local SettingsStore = {}
SettingsStore.__index = SettingsStore

local GLOBAL_SETTINGS_KEY = "fleuron"
local BOOK_PROFILE_KEY = "fleuron_profile_id"
local BOOK_CHAPTERS_KEY = "fleuron_chapters"

-- global_settings: G_reader_settings; book_settings: the open book's doc_settings.
function SettingsStore.new(global_settings, book_settings)
    return setmetatable({ global_settings = global_settings, book_settings = book_settings }, SettingsStore)
end

-- The global table, or {} when missing or broken.
function SettingsStore:readGlobalState()
    local global_state = self.global_settings:readSetting(GLOBAL_SETTINGS_KEY)
    if type(global_state) ~= "table" then
        return {}
    end
    return global_state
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
    local custom_profiles = self:readGlobalState().custom_profiles
    if type(custom_profiles) ~= "table" then
        return {}
    end
    return custom_profiles
end

function SettingsStore:saveCustomProfiles(custom_profiles)
    self:updateGlobalState(function(global_state) global_state.custom_profiles = custom_profiles end)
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
    local chapters = self.book_settings:readSetting(BOOK_CHAPTERS_KEY)
    if type(chapters) ~= "table" then
        return nil
    end
    return chapters
end

function SettingsStore:saveBookChapters(chapters)
    self.book_settings:saveSetting(BOOK_CHAPTERS_KEY, chapters)
end

return SettingsStore
