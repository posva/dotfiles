-- Appearance and terminal settings: ~/dotfiles/osx/rex.defaults.sh.
-- UI shortcuts take priority over these bindings.
-- Number shortcuts conflict with bracket keys on this keyboard layout.
for digit = 1, 9 do
  rex.unbind("cmd+[Digit" .. digit .. "]", "client.tab.goto")
end

rex.bind("cmd+[Digit3]", "client.tab.previous")
rex.bind("cmd+[Digit4]", "client.tab.next")

rex.bind("shift+pageup", "client.scroll.page_up")
rex.bind("shift+pagedown", "client.scroll.page_down")

local function send_text(key, text)
  rex.bind(key, function()
    local result, err = rex.block.call("com.superlogical.terminal", "write", { data = text })
    if err then error(err, 0) end
    return result ~= nil
  end)
end

-- Send page keys directly, without the client's native key translation.
send_text("pageup", "\27[5~")
send_text("pagedown", "\27[6~")
send_text("ctrl+enter", "gst\n")
send_text("shift+enter", "\n")
-- Send plain bytes to avoid extended key sequences in zsh vi mode.
send_text("shift+space", " ")
send_text("shift+backspace", "\127")
send_text("ctrl+d", "\004")

-- Cursor shader settings: ~/dotfiles/osx/rex.defaults.sh. See shaders.md.
-- CJK font mapping remains in Ghostty; no Rex setting was found for it.
-- U+4E00-9FFF, U+3400-4DBF, U+3000-303F, U+FF00-FFEF: LXGW WenKai Mono.
