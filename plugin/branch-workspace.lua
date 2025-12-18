-- Prevent loading the plugin twice
if vim.g.loaded_branch_workspace then
  return
end
vim.g.loaded_branch_workspace = true

-- Create user commands
vim.api.nvim_create_user_command("BranchWorkspace", function(opts)
  local branch_name = opts.args
  if branch_name == "" then
    vim.notify("Usage: :BranchWorkspace <branch-name>", vim.log.levels.ERROR)
    return
  end
  require("branch-workspace").work(branch_name)
end, {
  nargs = 1,
  desc = "Create/switch to a branch workspace",
  complete = function()
    -- Provide branch name completion
    local branches = require("branch-workspace").get_branches()
    return branches
  end,
})

vim.api.nvim_create_user_command("BranchWorkspaceReview", function(opts)
  local pr_number = opts.args
  if pr_number == "" then
    vim.notify("Usage: :BranchWorkspaceReview <pr-number>", vim.log.levels.ERROR)
    return
  end
  require("branch-workspace").review(pr_number)
end, {
  nargs = 1,
  desc = "Create/switch to a PR review workspace",
})

vim.api.nvim_create_user_command("BranchWorkspaceList", function()
  require("branch-workspace").list()
end, {
  nargs = 0,
  desc = "List all worktrees",
})

vim.api.nvim_create_user_command("BranchWorkspaceDelete", function(opts)
  local branch_name = opts.args
  if branch_name == "" then
    -- If no branch name provided, show error
    vim.notify("Usage: :BranchWorkspaceDelete <branch-name>", vim.log.levels.ERROR)
    return
  end
  local force = opts.bang
  require("branch-workspace").delete(branch_name, force)
end, {
  nargs = 1,
  bang = true,
  desc = "Delete a worktree (use ! to force)",
  complete = function()
    -- Provide completion from existing worktrees
    local worktrees = require("branch-workspace").get_worktrees()
    local branches = {}
    for _, wt in ipairs(worktrees) do
      if wt.branch then
        table.insert(branches, wt.branch)
      end
    end
    return branches
  end,
})

vim.api.nvim_create_user_command("BranchWorkspaceClean", function()
  require("branch-workspace").clean()
end, {
  nargs = 0,
  desc = "Clean up stale worktrees",
})
