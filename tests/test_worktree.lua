#!/usr/bin/env lua

-- Test suite for worktree creation functionality
-- Tests git worktree operations and parent directory creation

local function execute(cmd)
  local handle = io.popen(cmd .. " 2>&1")
  if not handle then
    return nil, false
  end
  local result = handle:read("*a")
  local success = handle:close()
  return result, success
end

local function test_worktree_creation()
  print("🧪 Testing worktree creation functionality")
  print(string.rep("=", 80))

  local tests_passed = 0
  local tests_failed = 0

  -- Test 1: Simple worktree creation
  print("\n📝 Test 1: Simple worktree without nested path")
  local result1, success1 = execute("git worktree add -b test-simple .worktrees/test-simple main")
  if success1 then
    print("✅ PASS: Simple worktree created")
    tests_passed = tests_passed + 1
  else
    print("❌ FAIL: Simple worktree creation failed")
    print("   Output: " .. (result1 or "no output"))
    tests_failed = tests_failed + 1
  end

  -- Test 2: Nested worktree WITH parent directory (simulates our fix)
  print("\n📝 Test 2: Nested worktree with existing parent directory")
  execute("mkdir -p .worktrees/feature")
  local result2, success2 = execute("git worktree add -b test-nested .worktrees/feature/test-nested main")
  if success2 then
    print("✅ PASS: Nested worktree created with parent dir")
    tests_passed = tests_passed + 1
  else
    print("❌ FAIL: Nested worktree creation failed")
    print("   Output: " .. (result2 or "no output"))
    tests_failed = tests_failed + 1
  end

  -- Test 3: Check directory structure
  print("\n📝 Test 3: Verify directory structure")
  local result3, _ = execute("ls -R .worktrees/ 2>/dev/null | head -20")
  if result3:match("test%-simple") and result3:match("test%-nested") then
    print("✅ PASS: Directory structure is correct")
    tests_passed = tests_passed + 1
  else
    print("❌ FAIL: Directory structure is incorrect")
    print("   Output: " .. (result3 or "no output"))
    tests_failed = tests_failed + 1
  end

  -- Test 4: Verify git worktree list
  print("\n📝 Test 4: Verify git worktree list")
  local result4, success4 = execute("git worktree list")
  if success4 and result4:match("test%-simple") and result4:match("test%-nested") then
    print("✅ PASS: Git worktree list shows all worktrees")
    tests_passed = tests_passed + 1
  else
    print("❌ FAIL: Git worktree list is incomplete")
    print("   Output: " .. (result4 or "no output"))
    tests_failed = tests_failed + 1
  end

  -- Test 5: Deep nesting with multiple levels
  print("\n📝 Test 5: Deep nesting with multiple levels")
  execute("mkdir -p .worktrees/deep/nested/path")
  local result5, success5 = execute("git worktree add -b test-deep .worktrees/deep/nested/path/test-deep main")
  if success5 then
    print("✅ PASS: Deep nested worktree created")
    tests_passed = tests_passed + 1
  else
    print("❌ FAIL: Deep nested worktree creation failed")
    print("   Output: " .. (result5 or "no output"))
    tests_failed = tests_failed + 1
  end

  -- Test 6: Multiple worktrees in same parent
  print("\n📝 Test 6: Multiple worktrees in same parent directory")
  execute("mkdir -p .worktrees/bugfix")
  local result6a, success6a = execute("git worktree add -b test-bugfix1 .worktrees/bugfix/test-bugfix1 main")
  local result6b, success6b = execute("git worktree add -b test-bugfix2 .worktrees/bugfix/test-bugfix2 main")
  if success6a and success6b then
    print("✅ PASS: Multiple worktrees in same parent created")
    tests_passed = tests_passed + 1
  else
    print("❌ FAIL: Failed to create multiple worktrees in same parent")
    if not success6a then print("   Output 1: " .. (result6a or "no output")) end
    if not success6b then print("   Output 2: " .. (result6b or "no output")) end
    tests_failed = tests_failed + 1
  end

  -- Cleanup
  print("\n🧹 Cleaning up test worktrees...")
  execute("git worktree remove .worktrees/test-simple --force 2>/dev/null")
  execute("git worktree remove .worktrees/feature/test-nested --force 2>/dev/null")
  execute("git worktree remove .worktrees/deep/nested/path/test-deep --force 2>/dev/null")
  execute("git worktree remove .worktrees/bugfix/test-bugfix1 --force 2>/dev/null")
  execute("git worktree remove .worktrees/bugfix/test-bugfix2 --force 2>/dev/null")
  execute("git branch -D test-simple test-nested test-deep test-bugfix1 test-bugfix2 2>/dev/null")
  execute("git worktree prune")
  execute("rm -rf .worktrees 2>/dev/null")
  print("✅ Cleanup complete")

  -- Summary
  print("\n" .. string.rep("=", 80))
  print("📊 Test Summary:")
  print(string.format("   ✅ Passed: %d", tests_passed))
  print(string.format("   ❌ Failed: %d", tests_failed))
  print(string.format("   📈 Total:  %d", tests_passed + tests_failed))

  if tests_failed == 0 then
    print("\n🎉 All tests passed!")
    return 0
  else
    print("\n⚠️  Some tests failed!")
    return 1
  end
end

-- Run tests
os.exit(test_worktree_creation())
