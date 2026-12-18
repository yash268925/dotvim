-- java と併用したときは java の jdtls 起動を止め、こちらだけを使う (判定は java 側)。
-- サーバー本体は setup 時に未取得ならダウンロードされる (stdpath('data')/intellij-lsp/server)。
return require('dotvim._lib.feature').define({
  name = 'intellij-lsp',
  specs = {
    { src = 'https://github.com/JetBrains/intellij-lsp.nvim' },
  },
  defaults = {
    -- キーマップは lsp の LspAttach にそろえる。references は grr を上書きする
    keymaps = false,
    references = false,
    -- ui が有効でないときに islands-dark が適用されないようにする
    colorscheme = false,
    -- 組み込み補完の自動表示、completeopt の変更、バッファローカルの <CR> は completion (nvim-ix) と競合する
    autotrigger = false,
    completeopt = false,
    enter_accepts_completion = false,
    -- nvim-ix が自動でシグネチャヘルプを出すため、二重に表示される
    signature_help = false,
    -- ウィンドウの foldmethod を expr に書き換え、nvim-ufo の折り畳みと競合する
    folding = false,
  },
  setup = function(opts)
    require('dotvim.intellij-lsp.android-aar').ensure_link()
    require('intellij-lsp').setup(opts)
  end,
})
