-- intellij-lsp.nvim のサーバーが Android の AAR 依存を解決できない問題のワークアラウンド。
-- 上流で直るまで、android-aar.init.gradle を Gradle の init.d へリンクしてサーバーの取り込みに効かせる。
local M = {}

local script = vim.fs.joinpath(
  vim.fs.dirname(vim.fs.normalize(debug.getinfo(1, 'S').source:sub(2))),
  'android-aar.init.gradle'
)

local link_name = 'intellij-lsp-android-aar.gradle'

---@param msg string
local function warn(msg)
  vim.notify('intellij-lsp: ' .. msg, vim.log.levels.WARN)
end

-- ユーザーが置いたファイルや別の先へのリンクを壊さないよう、上書きはしない
function M.ensure_link()
  local gradle_home = vim.env.GRADLE_USER_HOME
  if not gradle_home or gradle_home == '' then
    gradle_home = vim.fs.joinpath(vim.uv.os_homedir(), '.gradle')
  end
  local init_d = vim.fs.joinpath(gradle_home, 'init.d')
  local link = vim.fs.joinpath(init_d, link_name)

  local stat = vim.uv.fs_lstat(link)
  if stat then
    if stat.type == 'link' and vim.uv.fs_readlink(link) == script then
      return
    end
    warn(('%s が既にあるため、AAR 依存のワークアラウンドをリンクしません (リンク先: %s)'):format(link, script))
    return
  end

  if vim.fn.mkdir(init_d, 'p') == 0 then
    warn(init_d .. ' を作成できません')
    return
  end
  local ok, err = vim.uv.fs_symlink(script, link)
  if not ok then
    warn(('%s へのリンクを作成できません: %s'):format(link, err))
  end
end

return M
