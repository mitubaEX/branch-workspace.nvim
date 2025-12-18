local utils = require("branch-workspace.utils")
local config = require("branch-workspace.config")

local M = {}

-- Check if running inside tmux
function M.is_inside_tmux()
  return vim.env.TMUX ~= nil and vim.env.TMUX ~= ""
end

-- Get current tmux session name (if inside tmux)
function M.get_current_session()
  if not M.is_inside_tmux() then
    return nil
  end

  local result, success = utils.execute_command("tmux display-message -p '#S'")
  if not success or not result then
    return nil
  end

  return vim.trim(result)
end

-- Check if a tmux session exists
function M.session_exists(session_name)
  local result, success = utils.execute_command(string.format("tmux has-session -t '%s' 2>/dev/null", session_name))
  return success
end

-- Create a new tmux session with nvim
function M.create_session(session_name, worktree_path)
  local conf = config.get()

  if M.session_exists(session_name) then
    utils.debug("Tmux session already exists: " .. session_name)
    return true, nil
  end

  utils.info("Creating tmux session: " .. session_name, "💻")

  -- Build the command to run inside tmux
  -- The session will start nvim, and optionally exit after nvim closes
  local nvim_command = "nvim"

  local exit_command
  if conf.tmux.exit_after_nvim then
    exit_command = nvim_command
  else
    -- Keep the session alive after nvim exits
    exit_command = string.format("%s; exec $SHELL", nvim_command)
  end

  -- Create the tmux session in detached mode
  local command = string.format(
    "tmux new-session -d -s '%s' -c '%s' '%s'",
    session_name,
    worktree_path,
    exit_command
  )

  utils.debug("Creating session with command: " .. command)
  local result, success = utils.execute_command(command)

  if not success then
    return nil, "Failed to create tmux session: " .. (result or "unknown error")
  end

  utils.info("Tmux session created successfully", "🚀")
  return true, nil
end

-- Switch to a tmux session
function M.switch_to_session(session_name)
  if not M.session_exists(session_name) then
    return nil, "Tmux session does not exist: " .. session_name
  end

  local conf = config.get()
  local current_session = M.get_current_session()

  if M.is_inside_tmux() then
    -- Inside tmux: use switch-client
    utils.info("Switching to tmux session: " .. session_name, "🔄")

    -- Save current session name for potential switch back
    if conf.tmux.switch_back_on_exit and current_session then
      vim.env.BRANCH_WORKSPACE_PREV_SESSION = current_session
    end

    local command = string.format("tmux switch-client -t '%s'", session_name)
    local result, success = utils.execute_command(command)

    if not success then
      return nil, "Failed to switch tmux session: " .. (result or "unknown error")
    end
  else
    -- Outside tmux: use attach-session
    utils.info("Attaching to tmux session: " .. session_name, "🔗")

    local command = string.format("tmux attach-session -t '%s'", session_name)

    -- We need to actually execute this in a way that switches the terminal
    -- The best approach is to exit nvim and let the user's shell handle it
    vim.notify("Exiting Neovim to attach to tmux session: " .. session_name, vim.log.levels.INFO)
    vim.notify("Run: " .. command, vim.log.levels.INFO)

    -- Alternative: execute the command directly (this will suspend nvim)
    vim.cmd("!" .. command)
  end

  return true, nil
end

-- Kill a tmux session
function M.kill_session(session_name)
  if not M.session_exists(session_name) then
    return nil, "Tmux session does not exist: " .. session_name
  end

  utils.info("Killing tmux session: " .. session_name, "💀")
  local command = string.format("tmux kill-session -t '%s'", session_name)
  local result, success = utils.execute_command(command)

  if not success then
    return nil, "Failed to kill tmux session: " .. (result or "unknown error")
  end

  return true, nil
end

-- List all tmux sessions
function M.list_sessions()
  local result, success = utils.execute_command("tmux list-sessions -F '#{session_name}' 2>/dev/null")
  if not success or not result or result == "" then
    return {}
  end

  local sessions = {}
  for line in result:gmatch("[^\r\n]+") do
    table.insert(sessions, vim.trim(line))
  end

  return sessions
end

-- Create session and switch to it
function M.create_and_switch(session_name, worktree_path)
  -- Create session if it doesn't exist
  if not M.session_exists(session_name) then
    local _, err = M.create_session(session_name, worktree_path)
    if err then
      return nil, err
    end
  end

  -- Switch to the session
  return M.switch_to_session(session_name)
end

return M
