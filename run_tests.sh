#!/bin/bash

# Test runner for branch-workspace.nvim
# Runs all test suites and reports results

set -e

echo "🧪 Running branch-workspace.nvim test suite"
echo "============================================"

# Check if lua is installed
if ! command -v lua &> /dev/null; then
    echo "❌ Error: lua command not found"
    echo "Please install Lua 5.1 or later"
    exit 1
fi

# Check if git is installed
if ! command -v git &> /dev/null; then
    echo "❌ Error: git command not found"
    echo "Please install git"
    exit 1
fi

# Check if we're in a git repository
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "❌ Error: Not in a git repository"
    exit 1
fi

# Track test results
TOTAL_TESTS=0
FAILED_TESTS=0

# Run plugin logic tests
echo ""
echo "Running plugin logic tests..."
echo "============================================"
if lua tests/test_plugin_logic.lua; then
    echo "✅ Plugin logic tests passed"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
else
    echo "❌ Plugin logic tests failed"
    FAILED_TESTS=$((FAILED_TESTS + 1))
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
fi

# Run worktree creation tests
echo ""
echo "Running worktree creation tests..."
echo "============================================"
if lua tests/test_worktree.lua; then
    echo "✅ Worktree creation tests passed"
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
else
    echo "❌ Worktree creation tests failed"
    FAILED_TESTS=$((FAILED_TESTS + 1))
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
fi

# Summary
echo ""
echo "============================================"
echo "📊 Test Suite Summary"
echo "============================================"
echo "Total test suites: $TOTAL_TESTS"
echo "Passed: $((TOTAL_TESTS - FAILED_TESTS))"
echo "Failed: $FAILED_TESTS"
echo ""

if [ $FAILED_TESTS -eq 0 ]; then
    echo "🎉 All test suites passed!"
    exit 0
else
    echo "⚠️  Some test suites failed"
    exit 1
fi
