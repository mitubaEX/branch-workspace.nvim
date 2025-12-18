local M = {}

-- Default configuration
M.defaults = {
  -- worktreeディレクトリのベースパス
  worktree_dir = ".worktrees",

  -- direnv統合
  direnv = {
    enabled = true,
    copy_envrc = true,
    auto_allow = true,
  },

  -- tmux設定
  tmux = {
    -- nvim終了後にセッションを閉じるか
    exit_after_nvim = true,
    -- nvim終了後に前のセッションに戻るか（tmux内の場合）
    switch_back_on_exit = true,
  },

  -- デフォルトブランチの優先順位
  default_branches = { "main", "master", "develop" },

  -- PR fetch設定
  pr = {
    -- PRのリモート名
    remote = "origin",
    -- PRのrefspec形式
    refspec = "+refs/pull/%d/head:refs/remotes/origin/pr/%d",
  },

  -- Telescope統合
  telescope = {
    enabled = true,
  },

  -- デバッグログ
  debug = false,
}

-- Current configuration (will be merged with user config)
M.options = vim.deepcopy(M.defaults)

-- Setup function to merge user config with defaults
function M.setup(user_config)
  user_config = user_config or {}
  M.options = vim.tbl_deep_extend("force", M.defaults, user_config)
end

-- Get current configuration
function M.get()
  return M.options
end

-- Get a specific configuration value
function M.get_value(key)
  local keys = vim.split(key, ".", { plain = true })
  local value = M.options

  for _, k in ipairs(keys) do
    if type(value) ~= "table" then
      return nil
    end
    value = value[k]
  end

  return value
end

return M
