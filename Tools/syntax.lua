-- Syntax check for every file given on the command line (LuaJIT = Lua 5.1, as in WoW).
-- Usage: luajit Tools\syntax.lua file1.lua file2.lua ...
local bad = 0
for _, path in ipairs(arg) do
  local ok, err = loadfile(path)
  if not ok then
    print(err)
    bad = bad + 1
  end
end
print(("%d file(s) checked, %d with syntax errors"):format(#arg, bad))
os.exit(bad == 0 and 0 or 1)
