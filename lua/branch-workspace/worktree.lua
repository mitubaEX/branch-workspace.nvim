local utils = require("branch-workspace.utils")
local config = require("branch-workspace.config")

local M = {}

-- Get worktree directory path
function M.get_worktree_path(branch_name, git_root)
  local conf = config.get()
  local worktree_dir = conf.worktree_dir
  return utils.join_paths(git_root, worktree_dir, branch_name)
end

-- Check if a worktree exists
function M.exists(branch_name, git_root)
  local worktree_path = M.get_worktree_path(branch_name, git_root)
  return utils.directory_exists(worktree_path)
end

-- List all worktrees
function M.list(git_root)
  local result, success = utils.execute_command("git worktree list --porcelain", git_root)
  if not success or not result then
    return {}
  end

  local worktrees = {}
  local current_worktree = {}

  for line in result:gmatch("[^\r\n]+") do
    if line:match("^worktree ") then
      current_worktree.path = line:match("^worktree (.+)")
    elseif line:match("^branch ") then
      current_worktree.branch = line:match("^branch refs/heads/(.+)")
    elseif line == "" and current_worktree.path then
      table.insert(worktrees, current_worktree)
      current_worktree = {}
    end
  end

  -- Add last worktree if exists
  if current_worktree.path then
    table.insert(worktrees, current_worktree)
  end

  return worktrees
end

-- Create a new worktree
function M.create(branch_name, git_root)
  local worktree_path = M.get_worktree_path(branch_name, git_root)
  local conf = config.get()

  -- Check if worktree already exists
  if M.exists(branch_name, git_root) then
    utils.debug("Worktree already exists: " .. worktree_path)
    return worktree_path, nil
  end

  -- Ensure parent directory exists
  local parent_dir = vim.fn.fnamemodify(worktree_path, ":h")
  if not utils.directory_exists(parent_dir) then
    utils.debug("Creating parent directory: " .. parent_dir)
    local success, err = utils.create_directory(parent_dir)
    if not success then
      return nil, err
    end
  end

  utils.info("Creating worktree for branch: " .. branch_name, "🌳")

  -- Check if branch exists locally
  local branch_exists_local = utils.branch_exists(branch_name, git_root)

  -- Check if branch exists on remote
  local remote_branch = conf.pr.remote .. "/" .. branch_name
  local branch_exists_remote = utils.branch_exists(remote_branch, git_root)

  local command
  if branch_exists_local then
    -- Branch exists locally, just create worktree
    command = string.format("git worktree add '%s' %s", worktree_path, branch_name)
  elseif branch_exists_remote then
    -- Branch exists on remote, fetch and create worktree
    utils.info("Fetching remote branch: " .. branch_name, "🚚")
    local fetch_cmd = string.format("git fetch %s %s:%s", conf.pr.remote, branch_name, branch_name)
    local _, fetch_success = utils.execute_command(fetch_cmd, git_root)

    if not fetch_success then
      return nil, "Failed to fetch remote branch: " .. branch_name
    end

    command = string.format("git worktree add '%s' %s", worktree_path, branch_name)
  else
    -- Branch doesn't exist, create from default branch
    local default_branch = utils.get_default_branch(git_root, conf)
    utils.info("Creating new branch from: " .. default_branch, "🌱")
    command = string.format("git worktree add -b %s '%s' %s", branch_name, worktree_path, default_branch)
  end

  utils.debug("Executing: " .. command)
  local result, success = utils.execute_command(command, git_root)

  if not success then
    return nil, "Failed to create worktree: " .. (result or "unknown error")
  end

  -- Copy .envrc if enabled
  if conf.direnv.enabled and conf.direnv.copy_envrc then
    M.copy_envrc(git_root, worktree_path)
  end

  return worktree_path, nil
end

-- Copy .envrc from git root to worktree and run direnv allow
function M.copy_envrc(git_root, worktree_path)
  local conf = config.get()
  local source_envrc = utils.join_paths(git_root, ".envrc")
  local dest_envrc = utils.join_paths(worktree_path, ".envrc")

  if not utils.file_exists(source_envrc) then
    utils.debug("No .envrc file found in git root")
    return
  end

  -- Copy .envrc
  local copy_cmd = string.format("cp '%s' '%s'", source_envrc, dest_envrc)
  local _, copy_success = utils.execute_command(copy_cmd)

  if not copy_success then
    utils.warn("Failed to copy .envrc")
    return
  end

  utils.info("Copied .envrc to worktree", "📄")

  -- Run direnv allow if enabled
  if conf.direnv.auto_allow then
    local allow_cmd = string.format("direnv allow '%s'", dest_envrc)
    local _, allow_success = utils.execute_command(allow_cmd)

    if allow_success then
      utils.info("Direnv allowed for worktree", "🔓")
    else
      utils.warn("Failed to run direnv allow (direnv may not be installed)")
    end
  end
end

-- Delete a worktree
function M.delete(branch_name, git_root, force)
  local worktree_path = M.get_worktree_path(branch_name, git_root)

  if not M.exists(branch_name, git_root) then
    return nil, "Worktree does not exist: " .. worktree_path
  end

  local force_flag = force and "--force" or ""
  local command = string.format("git worktree remove %s '%s'", force_flag, worktree_path)

  utils.info("Deleting worktree: " .. branch_name, "🗑️")
  local result, success = utils.execute_command(command, git_root)

  if not success then
    return nil, "Failed to delete worktree: " .. (result or "unknown error")
  end

  return true, nil
end

-- Prune (clean up) stale worktrees
function M.prune(git_root)
  utils.info("Pruning stale worktrees", "🧹")
  local command = "git worktree prune"
  local result, success = utils.execute_command(command, git_root)

  if not success then
    return nil, "Failed to prune worktrees: " .. (result or "unknown error")
  end

  return true, nil
end

return M
