local autocmd = vim.api.nvim_create_autocmd

---@param group integer
return function(group)
  autocmd('TermOpen', {
    group = group,
    callback = function()
      vim.opt_local.number = false
      vim.opt_local.relativenumber = false
    end
  })

  -- プラグインは buftype をバッファ作成後に設定することがあるため、
  -- BufWinEnter だけでなく FileType と OptionSet でも判定する
  local function hide_listchars(buf)
    if vim.bo[buf].buftype == '' then
      return
    end
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.wo[win][0].list = false
      vim.w[win].dotvim_hid_listchars = true
    end
  end
  autocmd({ 'BufWinEnter', 'FileType', 'TermOpen' }, {
    group = group,
    callback = function(ev)
      hide_listchars(ev.buf)
    end
  })
  -- 同じウィンドウで新しいバッファを開くと直前のローカル値 (nolist) が引き継がれるため、
  -- ここで消したウィンドウに限りグローバル値に戻す
  autocmd('BufWinEnter', {
    group = group,
    callback = function(ev)
      local win = vim.api.nvim_get_current_win()
      if vim.bo[ev.buf].buftype ~= '' or not vim.w[win].dotvim_hid_listchars then
        return
      end
      vim.w[win].dotvim_hid_listchars = nil
      vim.wo[win][0].list = vim.api.nvim_get_option_value('list', { scope = 'global' })
    end
  })
  autocmd('OptionSet', {
    group = group,
    pattern = 'buftype',
    callback = function()
      hide_listchars(vim.api.nvim_get_current_buf())
    end
  })
end
