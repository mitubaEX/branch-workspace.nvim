local M = {}

-- Execute a shell command and return the result
function M.execute_command(command, cwd)
  local cmd = command
  if cwd then
    cmd = string.format("cd '%s' && %s", cwd, command)
  end

  local handle = io.popen(cmd .. " 2>&1")
  if not handle then
    return nil, "Failed to execute command: " .. command
  end

  local result = handle:read("*a")
  local success = handle:close()

  return result, success
end

-- Get git repository root directory
function M.get_git_root()
  local result, success = M.execute_command("git rev-parse --show-toplevel")
  if not success or not result then
    return nil, "Not in a git repository"
  end

  return vim.trim(result), nil
end

-- Check if a directory exists
function M.directory_exists(path)
  local stat = vim.loop.fs_stat(path)
  return stat and stat.type == "directory"
end

-- Check if a file exists
function M.file_exists(path)
  local stat = vim.loop.fs_stat(path)
  return stat and stat.type == "file"
end

-- Normalize path (remove trailing slash, expand home directory, etc.)
function M.normalize_path(path)
  -- Expand home directory
  if path:sub(1, 1) == "~" then
    path = vim.fn.expand(path)
  end

  -- Remove trailing slash
  if path:sub(-1) == "/" then
    path = path:sub(1, -2)
  end

  return path
end

-- Join paths
function M.join_paths(...)
  local parts = { ... }
  local path = table.concat(parts, "/")
  -- Normalize multiple slashes
  path = path:gsub("//+", "/")
  return path
end

-- Get branch name from worktree path
function M.get_branch_from_path(worktree_path)
  local result, success = M.execute_command("git rev-parse --abbrev-ref HEAD", worktree_path)
  if not success or not result then
    return nil
  end
  return vim.trim(result)
end

-- Check if a git branch exists (local or remote)
function M.branch_exists(branch_name, git_root)
  local result, _ = M.execute_command(string.format("git rev-parse --verify %s", branch_name), git_root)
  return result ~= nil and result ~= ""
end

-- Get default branch
function M.get_default_branch(git_root, config)
  local default_branches = config.default_branches or { "main", "master", "develop" }

  for _, branch in ipairs(default_branches) do
    if M.branch_exists(branch, git_root) then
      return branch
    end
  end

  return "main" -- fallback
end

-- Display message with optional icon
function M.notify(message, level, icon)
  level = level or vim.log.levels.INFO
  if icon then
    message = icon .. " " .. message
  end
  vim.notify(message, level, { title = "BranchWorkspace" })
end

-- Display info message
function M.info(message, icon)
  M.notify(message, vim.log.levels.INFO, icon)
end

-- Display warning message
function M.warn(message, icon)
  M.notify(message, vim.log.levels.WARN, icon)
end

-- Display error message
function M.error(message, icon)
  M.notify(message, vim.log.levels.ERROR, icon)
end

-- Create a tmux-compatible session name from branch name
function M.create_session_name(branch_name)
  -- Replace invalid characters for tmux session names
  local session_name = branch_name:gsub("[^a-zA-Z0-9_-]", "_")
  return session_name
end

-- Debug log (only if debug is enabled)
function M.debug(message)
  local config = require("branch-workspace.config")
  if config.get_value("debug") then
    M.notify("[DEBUG] " .. message, vim.log.levels.DEBUG)
  end
end

-- Create directory recursively (like mkdir -p)
function M.create_directory(path)
  local cmd = string.format("mkdir -p '%s'", path)
  local result, success = M.execute_command(cmd)
  if not success then
    return false, "Failed to create directory: " .. path .. " - " .. (result or "unknown error")
  end
  return true, nil
end

return M
