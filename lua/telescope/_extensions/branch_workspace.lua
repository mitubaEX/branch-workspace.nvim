local has_telescope, telescope = pcall(require, "telescope")
if not has_telescope then
  error("This extension requires telescope.nvim (https://github.com/nvim-telescope/telescope.nvim)")
end

local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")

local branch_workspace = require("branch-workspace")
local utils = require("branch-workspace.utils")
local tmux = require("branch-workspace.tmux")

-- Picker for existing worktrees
local function worktrees_picker(opts)
  opts = opts or {}

  local worktrees = branch_workspace.get_worktrees()

  if #worktrees == 0 then
    utils.info("No worktrees found")
    return
  end

  pickers
    .new(opts, {
      prompt_title = "Branch Worktrees",
      finder = finders.new_table({
        results = worktrees,
        entry_maker = function(entry)
          local branch = entry.branch or "(detached)"
          local path = entry.path

          return {
            value = entry,
            display = string.format("%s → %s", branch, path),
            ordinal = branch .. " " .. path,
            branch = branch,
            path = path,
          }
        end,
      }),
      sorter = conf.generic_sorter(opts),
      attach_mappings = function(prompt_bufnr, map)
        -- Default action: switch to worktree session
        actions.select_default:replace(function()
          actions.close(prompt_bufnr)
          local selection = action_state.get_selected_entry()
          if selection and selection.branch and selection.branch ~= "(detached)" then
            branch_workspace.work(selection.branch)
          else
            utils.error("Cannot switch to detached worktree")
          end
        end)

        -- Delete worktree
        map("i", "<C-d>", function()
          local selection = action_state.get_selected_entry()
          if selection and selection.branch and selection.branch ~= "(detached)" then
            actions.close(prompt_bufnr)
            branch_workspace.delete(selection.branch, false)
          else
            utils.error("Cannot delete detached worktree")
          end
        end)

        -- Force delete worktree
        map("i", "<C-f>", function()
          local selection = action_state.get_selected_entry()
          if selection and selection.branch and selection.branch ~= "(detached)" then
            actions.close(prompt_bufnr)
            branch_workspace.delete(selection.branch, true)
          else
            utils.error("Cannot delete detached worktree")
          end
        end)

        return true
      end,
    })
    :find()
end

-- Picker for branches
local function branches_picker(opts)
  opts = opts or {}

  local branches = branch_workspace.get_branches()

  if #branches == 0 then
    utils.info("No branches found")
    return
  end

  pickers
    .new(opts, {
      prompt_title = "Git Branches",
      finder = finders.new_table({
        results = branches,
        entry_maker = function(entry)
          return {
            value = entry,
            display = entry,
            ordinal = entry,
          }
        end,
      }),
      sorter = conf.generic_sorter(opts),
      attach_mappings = function(prompt_bufnr, map)
        -- Default action: create/switch to branch workspace
        actions.select_default:replace(function()
          actions.close(prompt_bufnr)
          local selection = action_state.get_selected_entry()
          if selection then
            branch_workspace.work(selection.value)
          end
        end)

        return true
      end,
    })
    :find()
end

-- Picker for tmux sessions related to worktrees
local function sessions_picker(opts)
  opts = opts or {}

  local sessions = tmux.list_sessions()

  if #sessions == 0 then
    utils.info("No tmux sessions found")
    return
  end

  pickers
    .new(opts, {
      prompt_title = "Tmux Sessions",
      finder = finders.new_table({
        results = sessions,
        entry_maker = function(entry)
          return {
            value = entry,
            display = entry,
            ordinal = entry,
          }
        end,
      }),
      sorter = conf.generic_sorter(opts),
      attach_mappings = function(prompt_bufnr, map)
        -- Default action: switch to session
        actions.select_default:replace(function()
          actions.close(prompt_bufnr)
          local selection = action_state.get_selected_entry()
          if selection then
            tmux.switch_to_session(selection.value)
          end
        end)

        -- Kill session
        map("i", "<C-d>", function()
          local selection = action_state.get_selected_entry()
          if selection then
            actions.close(prompt_bufnr)
            tmux.kill_session(selection.value)
          end
        end)

        return true
      end,
    })
    :find()
end

-- Export extension
return telescope.register_extension({
  exports = {
    worktrees = worktrees_picker,
    branches = branches_picker,
    sessions = sessions_picker,
  },
})
