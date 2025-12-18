local utils = require("branch-workspace.utils")
local config = require("branch-workspace.config")
local worktree = require("branch-workspace.worktree")

local M = {}

-- Validate PR number
function M.validate_pr_number(pr_number)
  local num = tonumber(pr_number)
  if not num or num <= 0 then
    return nil, "Invalid PR number: " .. tostring(pr_number)
  end
  return num, nil
end

-- Generate branch name for a PR
function M.get_pr_branch_name(pr_number)
  return string.format("pr-%d", pr_number)
end

-- Fetch a PR from remote
function M.fetch_pr(pr_number, git_root)
  local conf = config.get()
  local remote = conf.pr.remote
  local refspec = string.format(conf.pr.refspec, pr_number, pr_number)

  utils.info(string.format("Fetching PR #%d from %s", pr_number, remote), "🚚")

  local command = string.format("git fetch %s %s", remote, refspec)
  utils.debug("Executing: " .. command)

  local result, success = utils.execute_command(command, git_root)

  if not success then
    return nil, "Failed to fetch PR: " .. (result or "unknown error")
  end

  return true, nil
end

-- Create a worktree for a PR
function M.create_pr_worktree(pr_number, git_root)
  local num, err = M.validate_pr_number(pr_number)
  if err then
    return nil, err
  end

  local branch_name = M.get_pr_branch_name(num)
  local worktree_path = worktree.get_worktree_path(branch_name, git_root)

  -- Check if PR worktree already exists
  if worktree.exists(branch_name, git_root) then
    utils.info("PR worktree already exists: " .. branch_name, "📁")
    return worktree_path, nil, true -- true indicates it already existed
  end

  -- Fetch the PR
  local _, fetch_err = M.fetch_pr(num, git_root)
  if fetch_err then
    return nil, fetch_err
  end

  -- Create worktree from the fetched PR ref
  local conf = config.get()
  local pr_ref = string.format("%s/pr/%d", conf.pr.remote, num)

  utils.info("Creating worktree for PR #" .. num, "🌳")

  local command = string.format("git worktree add '%s' %s", worktree_path, pr_ref)
  utils.debug("Executing: " .. command)

  local result, success = utils.execute_command(command, git_root)

  if not success then
    return nil, "Failed to create PR worktree: " .. (result or "unknown error")
  end

  -- Copy .envrc if enabled
  if conf.direnv.enabled and conf.direnv.copy_envrc then
    worktree.copy_envrc(git_root, worktree_path)
  end

  return worktree_path, nil, false
end

-- Update an existing PR worktree with the latest changes
function M.update_pr_worktree(pr_number, git_root)
  local num, err = M.validate_pr_number(pr_number)
  if err then
    return nil, err
  end

  local branch_name = M.get_pr_branch_name(num)

  if not worktree.exists(branch_name, git_root) then
    return nil, "PR worktree does not exist: " .. branch_name
  end

  -- Fetch the latest PR changes
  local _, fetch_err = M.fetch_pr(num, git_root)
  if fetch_err then
    return nil, fetch_err
  end

  -- Pull the latest changes in the worktree
  local worktree_path = worktree.get_worktree_path(branch_name, git_root)
  local conf = config.get()
  local pr_ref = string.format("%s/pr/%d", conf.pr.remote, num)

  utils.info("Updating PR #" .. num .. " worktree", "🔄")

  local command = string.format("git reset --hard %s", pr_ref)
  utils.debug("Executing: " .. command)

  local result, success = utils.execute_command(command, worktree_path)

  if not success then
    return nil, "Failed to update PR worktree: " .. (result or "unknown error")
  end

  utils.info("PR worktree updated successfully", "✅")
  return worktree_path, nil
end

-- Get PR information (requires gh CLI)
function M.get_pr_info(pr_number, git_root)
  local num, err = M.validate_pr_number(pr_number)
  if err then
    return nil, err
  end

  -- Check if gh CLI is available
  local _, gh_available = utils.execute_command("command -v gh")
  if not gh_available then
    return nil, "GitHub CLI (gh) is not installed"
  end

  local command = string.format("gh pr view %d --json title,author,state,url", num)
  local result, success = utils.execute_command(command, git_root)

  if not success then
    return nil, "Failed to get PR info: " .. (result or "unknown error")
  end

  -- Parse JSON (basic parsing, could use a JSON library for robustness)
  local ok, json = pcall(vim.json.decode, result)
  if not ok then
    return nil, "Failed to parse PR info"
  end

  return json, nil
end

return M
