-- Puts the ornament CSS into KOReader's rendering without changing the EPUB file.
--
-- It wraps the reader's style tweak output (ReaderStyleTweak:getCssText), so our CSS comes after the user's own
-- tweaks. The wrapper asks for our CSS each time KOReader reads the tweak CSS, so a new choice needs no new hook.
-- Each opened book gets a new style tweak instance, so the hook is installed once per book.
-- An error while building our CSS is logged and the user's tweaks are kept: a plugin bug must never break a book.
local Event = require("ui/event")
local PluginLogger = require("fleuron/core/plugin_logger")
local ValueTypes = require("fleuron/core/value_types")

local StyleInjector = {}

-- Joins the tweak CSS and ours, leaving out empty parts.
function StyleInjector.appendCss(base_css_text, fleuron_css_text)
    if not ValueTypes.isNonEmptyString(fleuron_css_text) then
        return base_css_text
    end
    if not ValueTypes.isNonEmptyString(base_css_text) then
        return fleuron_css_text
    end
    return base_css_text .. "\n" .. fleuron_css_text
end

-- Hooks readFleuronCss() (returns CSS or nil) into the book; returns false if already hooked or not possible.
function StyleInjector.install(ui, readFleuronCss)
    local style_tweak = ui.styletweak
    if not style_tweak or style_tweak.is_fleuron_hook_installed then
        return false
    end
    local readOriginalCssText = style_tweak.getCssText
    style_tweak.getCssText = function(tweak_instance)
        local base_css_text = readOriginalCssText(tweak_instance)
        local has_succeeded, fleuron_css_text = pcall(readFleuronCss)
        if not has_succeeded then
            PluginLogger.warn("cannot build ornament CSS", fleuron_css_text)
            return base_css_text
        end
        return StyleInjector.appendCss(base_css_text, fleuron_css_text)
    end
    style_tweak.is_fleuron_hook_installed = true
    return true
end

-- Re-renders the book with the current CSS; KOReader may reload the book, which restarts the plugin.
function StyleInjector.reapply(ui)
    ui:handleEvent(Event:new("ApplyStyleSheet"))
end

return StyleInjector
