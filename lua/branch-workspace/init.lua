local config = require("branch-workspace.config")
local utils = require("branch-workspace.utils")
local worktree = require("branch-workspace.worktree")
local tmux = require("branch-workspace.tmux")
local pr = require("branch-workspace.pr")

local M = {}

-- Setup function
function M.setup(user_config)
  config.setup(user_config)

  -- Load Telescope extension if enabled
  if config.get_value("telescope.enabled") then
    local ok, telescope = pcall(require, "telescope")
    if ok then
      telescope.load_extension("branch_workspace")
    end
  end
end

-- Main work function: Create/switch to a branch workspace
function M.work(branch_name)
  -- Validate input
  if not branch_name or branch_name == "" then
    utils.error("Branch name is required")
    return
  end

  -- Get git root
  local git_root, err = utils.get_git_root()
  if err then
    utils.error(err)
    return
  end

  -- Create or get worktree
  local worktree_path, worktree_err = worktree.create(branch_name, git_root)
  if worktree_err then
    utils.error(worktree_err)
    return
  end

  -- Create session name
  local session_name = utils.create_session_name(branch_name)

  -- Create and switch to tmux session
  local _, tmux_err = tmux.create_and_switch(session_name, worktree_path)
  if tmux_err then
    utils.error(tmux_err)
    return
  end

  utils.info("Workspace ready for branch: " .. branch_name, "✅")
end

-- Review function: Create/switch to a PR review workspace
function M.review(pr_number)
  -- Validate input
  if not pr_number then
    utils.error("PR number is required")
    return
  end

  -- Get git root
  local git_root, err = utils.get_git_root()
  if err then
    utils.error(err)
    return
  end

  -- Create PR worktree
  local worktree_path, worktree_err, already_exists = pr.create_pr_worktree(pr_number, git_root)
  if worktree_err then
    utils.error(worktree_err)
    return
  end

  -- If worktree already exists, offer to update it
  if already_exists then
    local choice = vim.fn.confirm(
      string.format("PR #%s worktree already exists. Update it?", pr_number),
      "&Yes\n&No\n&Cancel",
      2
    )

    if choice == 1 then
      local _, update_err = pr.update_pr_worktree(pr_number, git_root)
      if update_err then
        utils.error(update_err)
        return
      end
    elseif choice == 3 then
      return
    end
  end

  -- Try to get PR info (optional, requires gh CLI)
  local pr_info, _ = pr.get_pr_info(pr_number, git_root)
  if pr_info then
    utils.info(string.format("PR #%s: %s", pr_number, pr_info.title), "📋")
  end

  -- Create session name
  local branch_name = pr.get_pr_branch_name(pr_number)
  local session_name = utils.create_session_name(branch_name)

  -- Create and switch to tmux session
  local _, tmux_err = tmux.create_and_switch(session_name, worktree_path)
  if tmux_err then
    utils.error(tmux_err)
    return
  end

  utils.info("PR review workspace ready: #" .. pr_number, "✅")
end

-- List all worktrees
function M.list()
  local git_root, err = utils.get_git_root()
  if err then
    utils.error(err)
    return
  end

  local worktrees = worktree.list(git_root)

  if #worktrees == 0 then
    utils.info("No worktrees found")
    return
  end

  print("\n📚 Worktrees:")
  print(string.rep("-", 80))

  for _, wt in ipairs(worktrees) do
    local branch = wt.branch or "(detached)"
    local path = wt.path
    print(string.format("  %s → %s", branch, path))
  end

  print(string.rep("-", 80))
  print(string.format("Total: %d worktree(s)\n", #worktrees))
end

-- Delete a worktree
function M.delete(branch_name, force)
  if not branch_name or branch_name == "" then
    utils.error("Branch name is required")
    return
  end

  local git_root, err = utils.get_git_root()
  if err then
    utils.error(err)
    return
  end

  -- Confirm deletion
  local choice = vim.fn.confirm(
    string.format("Delete worktree for branch '%s'?", branch_name),
    "&Yes\n&No",
    2
  )

  if choice ~= 1 then
    return
  end

  -- Check if there's an associated tmux session and kill it
  local session_name = utils.create_session_name(branch_name)
  if tmux.session_exists(session_name) then
    local kill_choice = vim.fn.confirm(
      string.format("Kill associated tmux session '%s'?", session_name),
      "&Yes\n&No",
      1
    )

    if kill_choice == 1 then
      local _, kill_err = tmux.kill_session(session_name)
      if kill_err then
        utils.warn(kill_err)
      end
    end
  end

  -- Delete worktree
  local _, delete_err = worktree.delete(branch_name, git_root, force)
  if delete_err then
    utils.error(delete_err)
    return
  end

  utils.info("Worktree deleted: " .. branch_name, "✅")
end

-- Clean up stale worktrees
function M.clean()
  local git_root, err = utils.get_git_root()
  if err then
    utils.error(err)
    return
  end

  local _, clean_err = worktree.prune(git_root)
  if clean_err then
    utils.error(clean_err)
    return
  end

  utils.info("Stale worktrees cleaned up", "✅")
end

-- Get list of worktrees (for Telescope integration)
function M.get_worktrees()
  local git_root, err = utils.get_git_root()
  if err then
    return {}
  end

  return worktree.list(git_root)
end

-- Get list of branches (for Telescope integration)
function M.get_branches()
  local git_root, err = utils.get_git_root()
  if err then
    return {}
  end

  local result, success = utils.execute_command("git branch --all --format='%(refname:short)'", git_root)
  if not success or not result then
    return {}
  end

  local branches = {}
  for line in result:gmatch("[^\r\n]+") do
    local branch = vim.trim(line)
    -- Filter out HEAD and remote tracking references
    if branch ~= "" and not branch:match("^HEAD") then
      -- Remove "origin/" prefix for remote branches
      branch = branch:gsub("^origin/", "")
      table.insert(branches, branch)
    end
  end

  return branches
end

return M
