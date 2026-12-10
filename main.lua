local Event = require("ui/event")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local time = require("ui/time")
local _ = require("fleuron_i18n").gettext

local Fleuron = WidgetContainer:extend{
    name = "fleuron",
    is_doc_only = true,
}

local SPIKE_SETTING_KEY = "fleuron_spike"
local MEASUREMENT_QUEUE_KEY = "fleuron_spike_measurement_queue"

-- Runs before ReaderUI sends ReadSettings, so a saved choice is part of the very first rendering.
function Fleuron:init()
    self.spike_css_text = self:buildSpikeCssFromState(self.ui.doc_settings:readSetting(SPIKE_SETTING_KEY))
    self:installSpikeCssHook()
    self.ui.menu:registerToMainMenu(self)
    local measurement_queue = G_reader_settings:readSetting(MEASUREMENT_QUEUE_KEY)
    if measurement_queue and measurement_queue.document_path == self.ui.document.file then
        UIManager:scheduleIn(3, function() self:runNextMeasurement() end)
    end
end

-- Feasibility spike: every run deletes the rendering cache and reopens the book, so KOReader's own
-- "loading took" / "rendering took" log lines measure a full DOM build and layout for that mode.
function Fleuron:startRenderingMeasurement()
    local chapter_selectors = self:readChapterSelectors()
    local pending_modes = {}
    for _round = 1, 3 do
        for _index, mode in ipairs({ "none", "png", "svg" }) do
            table.insert(pending_modes, mode)
        end
    end
    G_reader_settings:saveSetting(MEASUREMENT_QUEUE_KEY, {
        document_path = self.ui.document.file,
        chapter_selectors = chapter_selectors,
        pending_modes = pending_modes,
        completed_count = 0,
    })
    self:runNextMeasurement()
end

function Fleuron:runNextMeasurement()
    local measurement_queue = G_reader_settings:readSetting(MEASUREMENT_QUEUE_KEY)
    if not measurement_queue then
        return
    end
    local next_mode = table.remove(measurement_queue.pending_modes, 1)
    if not next_mode then
        G_reader_settings:delSetting(MEASUREMENT_QUEUE_KEY)
        logger.info("Fleuron spike: measurement finished")
        UIManager:show(InfoMessage:new{ text = "Rendering measurement finished" })
        return
    end
    measurement_queue.completed_count = measurement_queue.completed_count + 1
    G_reader_settings:saveSetting(MEASUREMENT_QUEUE_KEY, measurement_queue)
    if next_mode == "none" then
        self.ui.doc_settings:delSetting(SPIKE_SETTING_KEY)
    else
        self.ui.doc_settings:saveSetting(SPIKE_SETTING_KEY, {
            image_format = next_mode,
            use_heading_fallback = false,
            chapter_selectors = measurement_queue.chapter_selectors,
        })
    end
    logger.info("Fleuron spike: measurement run", measurement_queue.completed_count, "mode", next_mode)
    self.ui.document:invalidateCacheFile()
    self.ui:reloadDocument()
end

function Fleuron:buildSpikeCssFromState(spike_state)
    if type(spike_state) ~= "table" then
        return nil
    end
    if spike_state.diagnostic_rules then
        return table.concat(spike_state.diagnostic_rules, "\n")
    end
    local CssBuilder = require("spike/css_builder")
    return CssBuilder.buildTestCss({
        images = require("spike/test_ornament_images"),
        image_format = spike_state.image_format,
        chapter_selectors = spike_state.chapter_selectors or {},
        use_heading_fallback = spike_state.use_heading_fallback,
    })
end

-- Feasibility spike: append our CSS to whatever the style tweaks produce.
function Fleuron:installSpikeCssHook()
    local style_tweak = self.ui.styletweak
    if not style_tweak or style_tweak.fleuron_hook_installed then
        return
    end
    local original_get_css_text = style_tweak.getCssText
    local plugin = self
    style_tweak.getCssText = function(tweak_instance)
        local base_css_text = original_get_css_text(tweak_instance)
        if not plugin.spike_css_text then
            return base_css_text
        end
        if base_css_text and base_css_text ~= "" then
            return base_css_text .. "\n" .. plugin.spike_css_text
        end
        return plugin.spike_css_text
    end
    style_tweak.fleuron_hook_installed = true
end

function Fleuron:readChapterSelectors()
    local CssBuilder = require("spike/css_builder")
    local toc_entries = {}
    if self.ui.toc then
        self.ui.toc:fillToc()
        toc_entries = self.ui.toc.toc or {}
    end
    local sample_xpointers = {}
    for index = 1, math.min(6, #toc_entries) do
        table.insert(sample_xpointers, tostring(toc_entries[index].xpointer))
    end
    local document = self.ui.document
    local resolved_samples = {}
    local function resolveHeadingXPointer(xpointer)
        local succeeded, word_xpointer = pcall(document.getNextVisibleWordStart, document, xpointer)
        if succeeded and type(word_xpointer) == "string" and word_xpointer ~= "" then
            if #resolved_samples < 6 then
                table.insert(resolved_samples, word_xpointer)
            end
            return word_xpointer
        end
        return nil
    end
    local chapter_selectors = CssBuilder.buildChapterSelectors(toc_entries, resolveHeadingXPointer)
    logger.info("Fleuron spike: TOC xpointers", sample_xpointers, "first words", resolved_samples)
    return chapter_selectors, #toc_entries
end

function Fleuron:applySpikeCss(css_text, description)
    self.spike_css_text = css_text
    local start_time = time.now()
    self.ui:handleEvent(Event:new("ApplyStyleSheet"))
    local elapsed_milliseconds = time.to_ms(time.since(start_time))
    local is_rendering_delayed = self.ui.document.isRerenderingDelayed and self.ui.document:isRerenderingDelayed() or false
    local report = string.format("%s\nApply: %d ms\nCSS: %d KB\nRendering delayed: %s",
        description, elapsed_milliseconds, math.floor(#(css_text or "") / 1024), tostring(is_rendering_delayed))
    logger.info("Fleuron spike:", (report:gsub("\n", " | ")))
    UIManager:show(InfoMessage:new{ text = report })
end

function Fleuron:showSpikeOrnaments(image_format, use_heading_fallback)
    local chapter_selectors, toc_entry_count = self:readChapterSelectors()
    local spike_state = {
        image_format = image_format,
        use_heading_fallback = use_heading_fallback,
        chapter_selectors = use_heading_fallback and {} or chapter_selectors,
    }
    self.ui.doc_settings:saveSetting(SPIKE_SETTING_KEY, spike_state)
    local css_text = self:buildSpikeCssFromState(spike_state)
    local source_description = use_heading_fallback and "h1/h2 headings" or
        string.format("TOC: %d entries, %d selectors", toc_entry_count, #chapter_selectors)
    self:applySpikeCss(css_text, string.format("Ornaments %s (%s)", image_format:upper(), source_description))
end

function Fleuron:showChapterSelectors()
    local chapter_selectors, toc_entry_count = self:readChapterSelectors()
    local preview_lines = { string.format("TOC entries: %d\nSelectors: %d", toc_entry_count, #chapter_selectors) }
    for index = 1, math.min(5, #chapter_selectors) do
        table.insert(preview_lines, chapter_selectors[index])
    end
    logger.info("Fleuron spike: chapter selectors", chapter_selectors)
    UIManager:show(InfoMessage:new{ text = table.concat(preview_lines, "\n") })
end

function Fleuron:writePageImage(page_number, file_path)
    local Blitbuffer = require("ffi/blitbuffer")
    local visible_area = self.view.visible_area
    local page_image = Blitbuffer.new(visible_area.w, visible_area.h, Blitbuffer.TYPE_BB8)
    page_image:fill(Blitbuffer.COLOR_WHITE)
    self.ui.document:drawCurrentViewByPage(page_image, 0, 0, visible_area, page_number)
    page_image:writePNG(file_path)
    page_image:free()
end

function Fleuron:prepareImageDirectory()
    local DataStorage = require("datastorage")
    local lfs = require("libs/libkoreader-lfs")
    local output_directory = DataStorage:getDataDir() .. "/screenshots/fleuron_spike"
    lfs.mkdir(DataStorage:getDataDir() .. "/screenshots")
    lfs.mkdir(output_directory)
    return output_directory
end

function Fleuron:saveCurrentPageImages()
    local document = self.ui.document
    local output_directory = self:prepareImageDirectory()
    local current_page = document:getCurrentPage()
    local saved_files = {}
    for _index, page_number in ipairs({ current_page, current_page + 1 }) do
        if page_number <= document:getPageCount() then
            local file_path = string.format("%s/current_page%04d.png", output_directory, page_number)
            self:writePageImage(page_number, file_path)
            table.insert(saved_files, file_path)
        end
    end
    document:gotoPage(current_page)
    UIManager:setDirty(self.view.dialog, "full")
    logger.info("Fleuron spike: saved page images", saved_files)
    UIManager:show(InfoMessage:new{ text = string.format("Saved %d page images", #saved_files) })
end

-- Feasibility spike: the last two pages before every chapter start, where a tailpiece could be split or left alone.
function Fleuron:saveAllChapterEndImages()
    local document = self.ui.document
    local output_directory = self:prepareImageDirectory()
    self.ui.toc:fillToc()
    local toc_entries = self.ui.toc.toc or {}
    local original_page = document:getCurrentPage()
    local saved_count = 0
    local seen_pages = {}
    for chapter_index = 2, #toc_entries do
        local chapter_xpointer = toc_entries[chapter_index].xpointer
        local chapter_page = chapter_xpointer and document:getPageFromXPointer(chapter_xpointer)
        if chapter_page then
            for _index, page_number in ipairs({ chapter_page - 2, chapter_page - 1 }) do
                if page_number >= 1 and not seen_pages[page_number] then
                    seen_pages[page_number] = true
                    self:writePageImage(page_number, string.format("%s/end%02d_page%04d.png", output_directory, chapter_index, page_number))
                    saved_count = saved_count + 1
                end
            end
        end
    end
    document:gotoPage(original_page)
    UIManager:setDirty(self.view.dialog, "full")
    logger.info("Fleuron spike: saved chapter end images", saved_count)
    UIManager:show(InfoMessage:new{ text = string.format("Saved %d page images", saved_count) })
end

-- Feasibility spike: saves the page before each chapter start and the start page itself as PNG, so they can be inspected outside the emulator.
function Fleuron:saveChapterPageImages()
    local Blitbuffer = require("ffi/blitbuffer")
    local DataStorage = require("datastorage")
    local lfs = require("libs/libkoreader-lfs")
    local document = self.ui.document
    local visible_area = self.view.visible_area
    local output_directory = DataStorage:getDataDir() .. "/screenshots/fleuron_spike"
    lfs.mkdir(DataStorage:getDataDir() .. "/screenshots")
    lfs.mkdir(output_directory)
    self.ui.toc:fillToc()
    local toc_entries = self.ui.toc.toc or {}
    local original_page = document:getCurrentPage()
    local saved_files = {}
    local sampled_indexes = {}
    local seen_indexes = {}
    for _index, sampled_index in ipairs({ 1, math.floor(#toc_entries / 3), math.floor(#toc_entries * 2 / 3), #toc_entries }) do
        if sampled_index >= 1 and not seen_indexes[sampled_index] then
            seen_indexes[sampled_index] = true
            table.insert(sampled_indexes, sampled_index)
        end
    end
    for _index, chapter_index in ipairs(sampled_indexes) do
        local chapter_xpointer = toc_entries[chapter_index].xpointer
        local chapter_page = chapter_xpointer and document:getPageFromXPointer(chapter_xpointer)
        if chapter_page then
            for _index, page_number in ipairs({ chapter_page - 1, chapter_page }) do
                if page_number >= 1 then
                    local page_image = Blitbuffer.new(visible_area.w, visible_area.h, Blitbuffer.TYPE_BB8)
                    page_image:fill(Blitbuffer.COLOR_WHITE)
                    document:drawCurrentViewByPage(page_image, 0, 0, visible_area, page_number)
                    local file_path = string.format("%s/chapter%02d_page%04d.png", output_directory, chapter_index, page_number)
                    page_image:writePNG(file_path)
                    page_image:free()
                    table.insert(saved_files, file_path)
                end
            end
        end
    end
    document:gotoPage(original_page)
    UIManager:setDirty(self.view.dialog, "full")
    logger.info("Fleuron spike: saved page images", saved_files)
    UIManager:show(InfoMessage:new{ text = string.format("Saved %d page images", #saved_files) })
end

-- Feasibility spike: each candidate selector writes its own marker ([A], [B], ...) before the third TOC chapter.
function Fleuron:applySelectorDiagnostics()
    local CssBuilder = require("spike/css_builder")
    local document = self.ui.document
    self.ui.toc:fillToc()
    local toc_entries = self.ui.toc.toc or {}
    local chapter_entry = toc_entries[3] or toc_entries[1]
    if not chapter_entry or not chapter_entry.xpointer then
        UIManager:show(InfoMessage:new{ text = "No TOC entry" })
        return
    end
    local fragment_index = chapter_entry.xpointer:match("DocFragment%[(%d+)%]") or "1"
    local first_word_xpointer = document:getNextVisibleWordStart(chapter_entry.xpointer)
    local generated_selector = CssBuilder.convertXPointerToSelector(first_word_xpointer) or "nothing"
    local candidate_selectors = {
        { marker = "A", selector = "DocFragment" },
        { marker = "B", selector = "body > DocFragment" },
        { marker = "C", selector = "DocFragment:nth-of-type(" .. fragment_index .. ")" },
        { marker = "D", selector = "body > DocFragment:nth-of-type(" .. fragment_index .. ")" },
        { marker = "E", selector = "DocFragment:nth-of-type(" .. fragment_index .. ") > body" },
        { marker = "F", selector = "DocFragment:nth-of-type(" .. fragment_index .. ") p:nth-of-type(1)" },
        { marker = "G", selector = "DocFragment:nth-of-type(" .. fragment_index .. ") p" },
        { marker = "H", selector = generated_selector },
    }
    local diagnostic_rules = {}
    for _index, candidate in ipairs(candidate_selectors) do
        table.insert(diagnostic_rules, string.format('%s::before { content: "[%s]"; display: block; font-weight: bold; }',
            candidate.selector, candidate.marker))
    end
    local chapter_html = document:getHTMLFromXPointer(first_word_xpointer, 0, true) or ""
    logger.info("Fleuron spike: diagnostics", {
        toc_xpointer = chapter_entry.xpointer,
        first_word_xpointer = first_word_xpointer,
        rules = diagnostic_rules,
        first_block_html = chapter_html:sub(1, 600),
    })
    self.ui.doc_settings:saveSetting(SPIKE_SETTING_KEY, { diagnostic_rules = diagnostic_rules })
    self:applySpikeCss(table.concat(diagnostic_rules, "\n"), "Selector diagnostics")
end

function Fleuron:addToMainMenu(menu_items)
    menu_items.fleuron = {
        text = _("Fleuron"),
        sorting_hint = "typeset",
        sub_item_table = {
            {
                text = "Spike: ornaments PNG (TOC chapters)",
                callback = function() self:showSpikeOrnaments("png", false) end,
            },
            {
                text = "Spike: ornaments SVG (TOC chapters)",
                callback = function() self:showSpikeOrnaments("svg", false) end,
            },
            {
                text = "Spike: ornaments PNG (h1/h2 headings)",
                callback = function() self:showSpikeOrnaments("png", true) end,
            },
            {
                text = "Spike: selector diagnostics",
                callback = function() self:applySelectorDiagnostics() end,
            },
            {
                text = "Spike: measure rendering (none, PNG, SVG x3)",
                callback = function() self:startRenderingMeasurement() end,
            },
            {
                text = "Spike: save all chapter end pages",
                callback = function() self:saveAllChapterEndImages() end,
            },
            {
                text = "Spike: save current and next page images",
                callback = function() self:saveCurrentPageImages() end,
            },
            {
                text = "Spike: save chapter page images",
                callback = function() self:saveChapterPageImages() end,
            },
            {
                text = "Spike: show chapter selectors",
                callback = function() self:showChapterSelectors() end,
            },
            {
                text = "Spike: remove ornaments",
                callback = function()
                    self.ui.doc_settings:delSetting(SPIKE_SETTING_KEY)
                    self:applySpikeCss(nil, "Ornaments removed")
                end,
            },
        },
    }
end

return Fleuron
