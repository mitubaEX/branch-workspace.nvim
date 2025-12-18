#!/usr/bin/env lua

-- Test suite for plugin logic (without Neovim dependencies)
-- Tests utility functions and worktree path generation

print("🧪 Testing plugin worktree creation logic")
print(string.rep("=", 80))

local tests_passed = 0
local tests_failed = 0

-- Mock vim functions
_G.vim = {
  fn = {
    fnamemodify = function(path, modifier)
      if modifier == ":h" then
        -- Get parent directory
        return path:match("(.*/)[^/]+/?$") or path
      end
      return path
    end
  },
  loop = {
    fs_stat = function(path)
      local cmd = string.format("[ -e '%s' ] && echo exists", path)
      local handle = io.popen(cmd)
      if not handle then return nil end
      local result = handle:read("*a")
      handle:close()

      if result:match("exists") then
        local is_dir_cmd = string.format("[ -d '%s' ] && echo dir", path)
        local dir_handle = io.popen(is_dir_cmd)
        if not dir_handle then return nil end
        local dir_result = dir_handle:read("*a")
        dir_handle:close()

        if dir_result:match("dir") then
          return { type = "directory" }
        else
          return { type = "file" }
        end
      end
      return nil
    end
  },
  trim = function(s)
    return s:match("^%s*(.-)%s*$")
  end,
  log = {
    levels = {
      INFO = 1,
      WARN = 2,
      ERROR = 3,
      DEBUG = 4
    }
  },
  notify = function() end
}

-- Load the actual modules
package.path = package.path .. ";./lua/?.lua;./lua/?/init.lua"

-- Test config
local config = {
  get = function()
    return {
      worktree_dir = ".worktrees",
      default_branches = { "main", "master" },
      direnv = {
        enabled = false
      },
      pr = {
        remote = "origin"
      },
      debug = false
    }
  end,
  get_value = function(key)
    local conf = config.get()
    local keys = {}
    for k in key:gmatch("[^.]+") do
      table.insert(keys, k)
    end
    local value = conf
    for _, k in ipairs(keys) do
      value = value[k]
      if value == nil then return nil end
    end
    return value
  end
}

-- Test 1: Load utils module
print("\n📝 Test 1: Load utils.lua module")
local utils_ok, utils = pcall(dofile, "lua/branch-workspace/utils.lua")
if utils_ok then
  print("✅ PASS: utils.lua loaded successfully")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Failed to load utils.lua")
  print("   Error: " .. tostring(utils))
  tests_failed = tests_failed + 1
  os.exit(1) -- Can't continue without utils
end

-- Test 2: utils.create_directory
print("\n📝 Test 2: utils.create_directory function")
local test_dir = ".worktrees/test/create/directory"
os.execute("rm -rf .worktrees/test 2>/dev/null") -- Clean up first
local success, err = utils.create_directory(test_dir)
if success and not err then
  print("✅ PASS: Directory created successfully")
  tests_passed = tests_passed + 1

  -- Verify it exists
  if utils.directory_exists(test_dir) then
    print("✅ PASS: Directory exists check works")
    tests_passed = tests_passed + 1
  else
    print("❌ FAIL: Directory doesn't exist after creation")
    tests_failed = tests_failed + 1
  end
else
  print("❌ FAIL: " .. (err or "unknown error"))
  tests_failed = tests_failed + 2
end

-- Test 3: utils.join_paths
print("\n📝 Test 3: utils.join_paths function")
local joined = utils.join_paths("/Users/test", ".worktrees", "feature/branch")
print("   Input: '/Users/test', '.worktrees', 'feature/branch'")
print("   Output: '" .. joined .. "'")
if joined == "/Users/test/.worktrees/feature/branch" then
  print("✅ PASS: Path joining works correctly")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Expected '/Users/test/.worktrees/feature/branch', got '" .. joined .. "'")
  tests_failed = tests_failed + 1
end

-- Test 4: utils.join_paths with multiple slashes
print("\n📝 Test 4: utils.join_paths with multiple slashes")
local joined2 = utils.join_paths("/Users/test//", "/.worktrees//", "/feature/branch")
print("   Input: '/Users/test//', '/.worktrees//', '/feature/branch'")
print("   Output: '" .. joined2 .. "'")
if not joined2:match("//") then
  print("✅ PASS: Multiple slashes normalized")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Multiple slashes not normalized: " .. joined2)
  tests_failed = tests_failed + 1
end

-- Test 5: utils.create_session_name
print("\n📝 Test 5: utils.create_session_name function")
local test_cases = {
  { input = "feature/test-branch", expected_pattern = "^[a-zA-Z0-9_-]+$" },
  { input = "pr-123", expected_pattern = "^[a-zA-Z0-9_-]+$" },
  { input = "bugfix/issue#456", expected_pattern = "^[a-zA-Z0-9_-]+$" }
}

local session_test_passed = true
for _, test_case in ipairs(test_cases) do
  local session_name = utils.create_session_name(test_case.input)
  print("   Input: '" .. test_case.input .. "' → Output: '" .. session_name .. "'")
  if not session_name:match(test_case.expected_pattern) then
    print("   ❌ Session name contains invalid characters")
    session_test_passed = false
  end
end

if session_test_passed then
  print("✅ PASS: All session names contain only valid characters")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Some session names contain invalid characters")
  tests_failed = tests_failed + 1
end

-- Test 6: Load worktree module
print("\n📝 Test 6: Load worktree.lua module")
package.loaded["branch-workspace.config"] = config
local worktree_ok, worktree = pcall(dofile, "lua/branch-workspace/worktree.lua")
if worktree_ok then
  print("✅ PASS: worktree.lua loaded successfully")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Failed to load worktree.lua")
  print("   Error: " .. tostring(worktree))
  tests_failed = tests_failed + 1
  os.exit(1) -- Can't continue without worktree
end

-- Test 7: worktree.get_worktree_path
print("\n📝 Test 7: worktree.get_worktree_path function")
local git_root = "/Users/test/repo"
local branch_name = "feature/new-feature"
local worktree_path = worktree.get_worktree_path(branch_name, git_root)
print("   Git root: " .. git_root)
print("   Branch: " .. branch_name)
print("   Worktree path: " .. worktree_path)

local expected_path = "/Users/test/repo/.worktrees/feature/new-feature"
if worktree_path == expected_path then
  print("✅ PASS: Worktree path is correct")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Expected '" .. expected_path .. "', got '" .. worktree_path .. "'")
  tests_failed = tests_failed + 1
end

-- Test 8: Parent directory extraction
print("\n📝 Test 8: Parent directory extraction with vim.fn.fnamemodify")
local parent_dir = vim.fn.fnamemodify(worktree_path, ":h")
print("   Worktree path: " .. worktree_path)
print("   Parent dir: " .. parent_dir)
if parent_dir == "/Users/test/repo/.worktrees/feature/" or parent_dir == "/Users/test/repo/.worktrees/feature" then
  print("✅ PASS: Parent directory extraction works")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Unexpected parent directory: " .. parent_dir)
  tests_failed = tests_failed + 1
end

-- Test 9: utils.normalize_path
print("\n📝 Test 9: utils.normalize_path function")
local normalized = utils.normalize_path("/Users/test/path/")
print("   Input: '/Users/test/path/'")
print("   Output: '" .. normalized .. "'")
if normalized == "/Users/test/path" then
  print("✅ PASS: Trailing slash removed")
  tests_passed = tests_passed + 1
else
  print("❌ FAIL: Expected '/Users/test/path', got '" .. normalized .. "'")
  tests_failed = tests_failed + 1
end

-- Cleanup
print("\n🧹 Cleaning up test directories...")
os.execute("rm -rf .worktrees/test 2>/dev/null")
print("✅ Cleanup complete")

-- Summary
print("\n" .. string.rep("=", 80))
print("📊 Test Summary:")
print(string.format("   ✅ Passed: %d", tests_passed))
print(string.format("   ❌ Failed: %d", tests_failed))
print(string.format("   📈 Total:  %d", tests_passed + tests_failed))

if tests_failed == 0 then
  print("\n🎉 All tests passed!")
  os.exit(0)
else
  print("\n⚠️  Some tests failed!")
  os.exit(1)
end
