" Plugins
" -------------------------

call plug#begin('~/.vim/plugged')
Plug 'stevearc/oil.nvim'
Plug 'tpope/vim-surround'
Plug 'tpope/vim-fugitive'
Plug 'tpope/vim-repeat'
Plug 'tpope/vim-commentary'
Plug 'tpope/vim-unimpaired'
Plug 'moll/vim-bbye' " dependency for vim-symlink
Plug 'aymericbeaumet/vim-symlink'
Plug 'matze/vim-move'
Plug 'terryma/vim-expand-region'
Plug 'arecarn/vim-crunch'
Plug 'github/copilot.vim'
Plug 'nvim-lua/plenary.nvim'
Plug 'CopilotC-Nvim/CopilotChat.nvim'
Plug 'airblade/vim-gitgutter'
Plug 'mattn/emmet-vim'
Plug 'dbakker/vim-paragraph-motion'
Plug 'chrisbra/matchit'
Plug 'justinmk/vim-sneak'
Plug 'mechatroner/rainbow_csv'
Plug 'godlygeek/tabular', { 'on': 'Tabularize' }
Plug 'MeanderingProgrammer/render-markdown.nvim'
Plug 'windwp/nvim-autopairs'
Plug 'karb94/neoscroll.nvim'
Plug 'bronson/vim-trailing-whitespace'
Plug 'google/vim-searchindex'
Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'
Plug 'lbrayner/vim-rzip'
Plug 'w0rp/ale'
Plug 'sbdchd/neoformat'
Plug 'ap/vim-buftabline'
Plug 'itchyny/lightline.vim'
Plug 'vimpostor/vim-lumen', { 'on': [] }   " lazy: loaded after VimEnter via s:LoadLumen()
Plug 'rakr/vim-one'
call plug#end()

for f in glob('$HOME/.dotfiles/vim/plugins/*.vim', 0, 1)
  execute 'source' f
endfor

" Key Bindings
" -------------------------

" search files and buffers
nmap <silent><C-p> :Fzf<CR>
imap <silent><C-p> <Esc>:Fzf<CR>
nmap <silent><Leader><CR> :Buffers<CR>
nmap <silent><Leader>f :Ag<CR>

function! s:FzfColors()
  if &background ==# 'dark'
    return 'gutter:#8892a4,bg+:#2d4f6e,fg+:#e8f0fe'
  else
    return 'gutter:#8892a4,bg+:#bee3f8,fg+:#1a365d'
  endif
endfunction

function! s:RunFzf()
  call fzf#run(fzf#wrap({
      \ 'options': '--prompt=🔍  --reverse --no-separator --pointer=  '
      \          . '--color=spinner:250,' . s:FzfColors() . ',prompt:#625F50,hl+:#E75544,hl:#E75544,info:#FAFAFA '
      \          . '--bind change:top'
      \ }))
endfunction

command! Fzf call s:RunFzf()

" toggle comment
nmap <M-/> <Plug>CommentaryLine j0
vmap <M-/> <Plug>Commentary

" format buffer
nmap <silent><Leader>l :Neoformat<CR>
vmap <silent><Leader>l :Neoformat<CR>

" navigate to error
nmap <silent> <f2> <Plug>(ale_next_wrap)
nmap <silent> <S-f2> <Plug>(ale_previous_wrap)


" Other
" -------------------------

" colorscheme
colorscheme one
highlight Normal ctermbg=white
highlight Directory gui=bold
if !exists("g:neovide") | highlight Comment gui=italic | endif
highlight Search guibg=#EBCB8B guifg=#3C3C3C
highlight Incsearch gui=none guibg=LightGoldenrod1 guifg=#3C3C3C
call one#highlight('xmlNamespace', 'e45649', '', 'none')
call one#highlight('xmlAttribPunct', 'e45649', '', 'none')
highlight luaFunc guifg=none
highlight PmenuSel guibg=#4078f2 guifg=white
highlight NormalFloat guibg=none
highlight FloatBorder guifg=#A0A0A8
highlight SignColumn guibg=NONE ctermbg=NONE

" match iTerm2 pane divider color
function! s:UpdateSeparatorColor() abort
    if &background ==# 'dark'
        highlight WinSeparator guifg=#474C53 guibg=#282C34
        highlight BufTabLineHidden guifg=#9DA5B4
        highlight BufTabLineActive gui=NONE guifg=#000000 guibg=#ABB2BF
        if exists('g:neovide')
            highlight Normal guibg=#282C34
        else
            highlight Normal guibg=NONE
        endif
    else
        highlight WinSeparator guifg=#D5D4D4 guibg=#FAFAFA
        highlight BufTabLineHidden guifg=#555965
        if exists('g:neovide')
            highlight Normal guibg=#FAFAFA
        else
            highlight Normal guibg=NONE
        endif
    endif
    if exists('g:neovide')
        highlight Cursor gui=NONE guifg=#282C34 guibg=#A6C18F
    endif
    if exists('*lightline#colorscheme')
        runtime! autoload/lightline/colorscheme/one.vim
        if &background ==# 'dark'
            let l:bar = [['#9DA5B4', '#474C53', 145, 240]]
            call extend(g:lightline#colorscheme#one#palette.inactive,
                  \ {'left': l:bar + l:bar, 'middle': l:bar, 'right': l:bar})
        endif
        silent! call lightline#colorscheme()
        silent! call lightline#update()
    endif
endfunction

augroup SeparatorColor
    autocmd!
    autocmd User LumenDark  call s:UpdateSeparatorColor()
                         \| silent! call writefile(['dark'],  expand('~/.cache/nvim/lumen_bg'))
    autocmd User LumenLight call s:UpdateSeparatorColor()
                         \| silent! call writefile(['light'], expand('~/.cache/nvim/lumen_bg'))
    autocmd ColorScheme *   call s:UpdateSeparatorColor()
    autocmd VimEnter *      call s:UpdateSeparatorColor()
augroup END

" Read cached background so we never run system() at startup for theme detection.
" The cache is written by the LumenLight/LumenDark autocmds below.
let s:lumen_cache = expand('~/.cache/nvim/lumen_bg')
if filereadable(s:lumen_cache)
  let &background = readfile(s:lumen_cache)[0]
endif

" Load vim-lumen after startup so its system() dark-mode check (~49ms) doesn't
" block the initial render. lumen#update() is called explicitly because
" VimEnter will have already fired when plug#load runs.
function! s:LoadLumen() abort
    silent! call mkdir(fnamemodify(s:lumen_cache, ':h'), 'p')
    call plug#load('vim-lumen')
    silent! call lumen#update()
endfunction
autocmd VimEnter * ++once call s:LoadLumen()

" colorscheme for terminal
let g:terminal_color_0 = '#3c3c3c'
let g:terminal_color_1 = '#e45649'
let g:terminal_color_2 = '#50a14f'
let g:terminal_color_3 = '#ebcb8b'
let g:terminal_color_4 = '#4078f2'
let g:terminal_color_5 = '#a626a4'
let g:terminal_color_6 = '#0184bc'
let g:terminal_color_7 = '#a0a1a7'
let g:terminal_color_8 = '#3c3c3c'
let g:terminal_color_9 = '#e45649'
let g:terminal_color_10 = '#50a14f'
let g:terminal_color_11 = '#c18401'
let g:terminal_color_12 = '#4078f2'
let g:terminal_color_13 = '#a626a4'
let g:terminal_color_14 = '#0184bc'
let g:terminal_color_15 = '#fafafa'

" buffline
let g:buftabline_show = 1
let g:buftabline_indicators = 1

augroup BufTablineTabBehavior
    autocmd!
    autocmd TabNew * tabonly
augroup END

" gitgutter
let g:gitgutter_realtime = 1
let g:gitgutter_sign_added = '█'
let g:gitgutter_sign_modified = '█'
let g:gitgutter_sign_removed = '▁'
let g:gitgutter_sign_modified_removed = '█'

" fzf
let g:fzf_layout = { 'down': '~30%' }
let $FZF_DEFAULT_COMMAND = 'fd --hidden --strip-cwd-prefix --exclude .git --exclude .npm --exclude .cache --exclude node_modules --exclude __pycache__ --exclude .venv --exclude venv --exclude target --exclude .gradle --exclude .m2'

" search files in git root directory
function! s:find_git_root()
  return system('git rev-parse --show-toplevel 2> /dev/null')[:-2]
endfunction
command! ProjectFiles execute 'Files' s:find_git_root()

" vinegar
let g:netrw_fastbrowse = 0
" don't show hidden files
let g:netrw_list_hide = '\(^\|\s\s\)\zs\.\S\+'

" vim-move
let g:move_key_modifier = 'C-S'
let g:move_key_modifier_visualmode = 'C-S'

" vim-sneak
let g:sneak#use_ic_scs = 1

" apply macro to selected lines
xnoremap @ :<C-u>call ExecuteMacroOverVisualRange()<CR>
function! ExecuteMacroOverVisualRange()
  echo "@".getcmdline()
  execute ":'<,'>normal @".nr2char(getchar())
endfunction

" neoformat
autocmd FileType javascript,typescript setlocal formatprg=prettier
    \\ --print-width\ 120
    \\ --single-quote
    \\ --trailing-comma\ es5
autocmd FileType xml,html setlocal formatprg=js-beautify\ --type\ html\ --quiet\ --wrap-line-length\ 120\ -
autocmd FileType lua setlocal formatprg=luafmt\ --indent-count\ 2\ --stdin
let g:neoformat_enabled_json = ['jq']
let g:neoformat_basic_format_align = 1
let g:neoformat_basic_format_retab = 1
let g:neoformat_try_formatprg = 1
let g:shfmt_opt="-ci -sr"

" ale
let g:ale_lint_on_text_changed = 'never'
let g:ale_lint_on_enter = 0
let g:ale_linters = { 'markdown': [] }
let g:ale_sign_error = '✖︎'
let g:ale_sign_warning = '⚠'
autocmd InsertLeave,TextChanged * silent! if (&filetype ==# 'json' || &filetype ==# 'xml') | ALELint | endif
highlight ALEError guibg=#e45649 guifg=white cterm=undercurl

" emmet
let g:user_emmet_install_global = 0
autocmd FileType html,css EmmetInstall
autocmd FileType html,css imap <silent><expr><tab> emmet#expandAbbrIntelligent("\<tab>")

" copilot
imap <silent><script><expr> <M-f> copilot#AcceptWord("\<Esc>ea")

" fix whitespace
autocmd BufEnter * highlight clear ExtraWhitespace      " don't show whitespace
autocmd BufWrite * FixWhitespace

" show highlight groups at cursor
nmap <Leader>k :call <SID>SynStack()<CR>
function! <SID>SynStack()
    if !exists("*synstack")
        return
    endif
    echo map(synstack(line('.'), col('.')), 'synIDattr(v:val, "name")')
endfunc

" lightline
let g:lightline = {
    \ 'colorscheme': 'one',
    \ 'active': {
    \   'left': [ [ 'mode', 'paste' ],
    \             [ 'fugitive', 'readonly', 'filename', 'modified' ] ],
    \   'right': [ [ 'lineinfo' ], [ 'percent' ], [ 'filetype' ] ]
    \ },
    \ 'component': {
    \   'readonly': '%{&filetype=="help"?"":&readonly?"":""}',
    \   'modified': '%{&filetype=="help"?"":&modified?"+":&modifiable?"":"-"}',
    \   'fugitive': '%{exists("*fugitive#head")?fugitive#head():""}'
    \ },
    \ 'component_visible_condition': {
    \   'readonly': '(&filetype!="help"&& &readonly)',
    \   'modified': '(&filetype!="help"&&(&modified||!&modifiable))',
    \   'fugitive': '(exists("*fugitive#head") && ""!=fugitive#head())'
    \ },
    \ 'separator': { 'left': '', 'right': '' },
    \ 'subseparator': { 'left': '', 'right': '' }
    \ }

" remove undo files which have not been modified for 30 days
function! Tmpwatch(path, days)
    let l:path = expand(a:path)
    if isdirectory(l:path)
        for file in split(globpath(l:path, "*"), "\n")
            if localtime() > getftime(file) + 86400 * a:days && delete(file) != 0
                echo "Tmpwatch(): Error deleting '" . file . "'"
            endif
        endfor
    else
        echo "Tmpwatch(): Directory '" . l:path . "' not found and will be created"
        execute '!mkdir -p ' . shellescape(l:path)
    endif
endfunction

call Tmpwatch(&undodir, 30)

" Add open recent files to macOS Recent Items
let g:addtorecent_ignore_files = ['COMMIT_EDITMSG']
function! AddToRecentIfNeeded(filepath) abort
  " Only proceed if file exists
  if !filereadable(a:filepath)
    return
  endif

  " Get the filename (not the path)
  let l:filename = fnamemodify(a:filepath, ':t')

  " Check against ignore list
  for ignored in g:addtorecent_ignore_files
    if l:filename ==# ignored
      return
    endif
  endfor

  let l:bin_path = expand('$HOME') . '/.dotfiles/macos/AddToRecent'
  if executable(l:bin_path)
    call jobstart([l:bin_path, a:filepath])
  endif
endfunction

autocmd BufReadPost * call AddToRecentIfNeeded(expand('%:p'))

if has('nvim')
    if (has("termguicolors"))
        set termguicolors
    endif
    set signcolumn=yes

    " no line highlight in terminal
    autocmd TermOpen * setlocal listchars= | set nocursorline | set nocursorcolumn

    tnoremap jj <C-\><C-n>
    tnoremap kk <C-\><C-n>

    autocmd! FileType fzf
    autocmd  FileType fzf setlocal laststatus=0 noruler titlestring=fzf
        \| autocmd BufLeave <buffer> set laststatus=2 ruler titlestring=%F%a%r%m
endif

" neovide
function! s:NeovideFixStartup() abort
    for buf in getbufinfo({'buflisted': 1})
        if !empty(get(buf, 'name', '')) && empty(getbufvar(buf.bufnr, '&filetype'))
            let winid = bufwinid(buf.bufnr)
            if winid != -1
                call win_execute(winid, 'filetype detect')
            endif
        endif
    endfor
endfunction

if exists("g:neovide")
    " filetype and syntax can be wiped by the colorscheme reload cascade that
    " neovide_theme='auto' triggers at UIEnter; re-detect after it settles
    autocmd UIEnter * call timer_start(0, {_ -> s:NeovideFixStartup()})
    autocmd BufEnter * if !empty(expand('%')) && empty(&filetype) | filetype detect | endif

    let g:neovide_hide_mouse_when_typing = v:true
    nmap <silent><D-w> :confirm qa<CR>
    " fzf
    command! -bang Ag
    \  call fzf#vim#ag(<q-args>,
    \    fzf#vim#with_preview({'options': ['--layout=reverse', '--pointer= ', '--color=spinner:250,' . s:FzfColors() . ',prompt:#625F50,hl+:#E75544,hl:#E75544,info:#FAFAFA', '--bind=change:top']}),
    \    <bang>0)

    nmap <silent><D-p> :Fzf<CR>
    imap <silent><D-p> <Esc>:Fzf<CR>

    " copilot
    imap <silent><script><expr> <M-Right> copilot#AcceptWord("\<Esc>ea")

    " toggle comment
    nmap <D-S-m> <Plug>CommentaryLine j0
    vmap <D-S-m> <Plug>Commentary

    " rollback chunk
    nmap <M-D-z> <Leader>hu

    " vim move, move line up/down with shift+ctrl+j/k
    let g:move_key_modifier = 'C-S'
    let g:move_key_modifier_visualmode = 'C-S'

    " paste
    inoremap <D-v> <C-r>+
    cnoremap <D-v> <C-r>+
endif

" make current file or oil folder the working directory
nnoremap <Leader>h :call <SID>SetWorkingDir()<CR>

function! s:SetWorkingDir()
  if expand('%:p') =~# '^oil://'
    let l:dir = substitute(expand('%:p'), '^oil://', '', '')
    execute 'lcd' fnameescape(l:dir)
    echo 'Working directory: ' . l:dir
  else
    execute 'lcd' expand('%:p:h')
    echo 'Working directory: ' . expand('%:p:h')
  endif
endfunction


lua << EOF
require("nvim-autopairs").setup {}
require("render-markdown").setup {
  render_modes = true,
  anti_conceal = { disabled_modes = { "n", "c" } },
  win_options = { concealcursor = { rendered = "nc" } },
  heading = { enabled = false },
  paragraph = { enabled = false },
  code = { enabled = false },
  dash = { enabled = false },
  bullet = { enabled = false },
  checkbox = { enabled = false },
  quote = { enabled = false },
  sign = { enabled = false },
  html = { enabled = false },
  latex = { enabled = false },
  yaml = { enabled = false },
  inline_highlight = { enabled = false },
  pipe_table = { style = "normal" },
  link = { enabled = false },
}
local function markdown_headings()
  for level, src in ipairs({ "Function", "Statement", "Type", "String", "Keyword", "Keyword" }) do
    local fg = vim.api.nvim_get_hl(0, { name = src, link = false }).fg
    vim.api.nvim_set_hl(0, "@markup.heading." .. level .. ".markdown", { fg = fg, bold = true })
  end
end
markdown_headings()
vim.api.nvim_create_autocmd("ColorScheme", { callback = markdown_headings })
vim.keymap.set("n", "gf", function()
  local urls = require("vim.ui")._get_urls()
  local url = urls[1]
  if url and url:match("^%a[%w+.-]*://") then
    vim.ui.open(url)
  else
    local ok, err = pcall(vim.cmd, "normal! gf")
    if not ok then
      vim.notify(err:gsub("^.-(E%d+:)", "%1"), vim.log.levels.WARN)
    end
  end
end, { desc = "Open link or URL in browser, else file under cursor" })
local neoscroll = require("neoscroll")
neoscroll.setup {}

vim.keymap.set({ "n", "v", "x" }, "<C-u>", function()
  neoscroll.ctrl_u({ duration = 150 })
end)
vim.keymap.set({ "n", "v", "x" }, "<C-d>", function()
  neoscroll.ctrl_d({ duration = 150 })
end)

require("oil").setup({
  delete_to_trash = true,
  keymaps = {
    ["<C-p>"] = false,
    ["<C-h>"] = false,
    ["<C-l>"] = false,
  }
})

vim.keymap.set("n", "-", "<CMD>Oil<CR>", { desc = "Open parent directory" })

-- Defer CopilotChat setup so plenary/treesitter/tiktoken don't load at startup.
-- By the time the user presses a key the deferred fn has already run.
vim.defer_fn(function()
  require("CopilotChat").setup {
    window = {
      layout = 'float',
      relative = 'cursor',
      width = 1,
      height = 0.4,
      row = 1,
      border = 'rounded',
    },
    show_folds = false,
    auto_insert_mode = true, -- Automatically enter insert mode when opening window and on new prompt
    mappings = {
      complete = {
        insert = '<C-n>',
      },
      submit_prompt = {
        normal = '<CR>',
        insert = '<CR>',
      },
    }
  }
end, 0)

vim.keymap.set({'n', 'v'}, "<Leader>q", function()
    if vim.fn.line('.') > (vim.fn.winheight(0) / 2) then
        vim.cmd('normal! zz')
    end

    vim.cmd("CopilotChatOpen")
end, { desc = "Open CopilotChat quick chat" })

local open_chat_keymap = '<C-S-c>'
vim.keymap.set({'n', 'v', 'i'}, open_chat_keymap, function()
  local pane_width = vim.api.nvim_win_get_width(0)
  local layout = pane_width > 100 and 'vertical' or 'horizontal'

  require("CopilotChat").toggle({
    window = {
      layout = layout,
      width = 0.35,
    },
    auto_insert_mode = false,
  }) end, { desc = "Open CopilotChat" })
EOF

