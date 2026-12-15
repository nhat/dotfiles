if !has('timers') || !exists('*win_gettype') || !exists('*state') || !exists('##SafeState')
  finish
endif

let s:ratio = 0.618
let s:flag = expand('~/.config/rex/golden_ratio.disabled')
let s:excluded_filetypes = ['fugitive', 'qf', 'help', 'oil', 'fzf']
let s:pending = get(s:, 'pending', 0)

function! s:Eligible(winid) abort
  let l:buf = winbufnr(a:winid)
  return index(['', 'preview'], win_gettype(a:winid)) >= 0
        \ && getbufvar(l:buf, '&buftype') ==# ''
        \ && bufname(l:buf) !~# '^oil://'
        \ && index(s:excluded_filetypes, getbufvar(l:buf, '&filetype')) < 0
endfunction

function! s:SplitAxes(node, winid) abort
  if a:node[0] ==# 'leaf'
    return a:node[1] == a:winid ? {} : v:null
  endif
  for l:child in a:node[1]
    let l:axes = s:SplitAxes(l:child, a:winid)
    if type(l:axes) == v:t_dict
      let l:axes[a:node[0]] = 1
      return l:axes
    endif
  endfor
  return v:null
endfunction

function! s:ColumnRows(tiled) abort
  let l:col = win_screenpos(0)[1]
  let l:rows = 0
  for l:id in a:tiled
    let l:start = win_screenpos(l:id)[1]
    if l:start <= l:col && l:col <= l:start + winwidth(l:id)
      let l:rows += winheight(l:id)
    endif
  endfor
  return l:rows
endfunction

function! s:PopupVisible(tiled) abort
  if exists('*popup_list')
    return len(filter(popup_list(), {_, id -> popup_getpos(id).visible})) > 0
  endif
  return len(filter(copy(a:tiled), {_, id -> win_gettype(id) ==# 'popup'
        \ && !get(nvim_win_get_config(id), 'hide', 0)})) > 0
endfunction

function! s:Apply() abort
  if !s:pending || state('x') !=# ''
    return
  endif
  let s:pending = 0
  let l:winid = win_getid()
  if !empty(getftype(s:flag)) || !s:Eligible(l:winid)
    return
  endif
  let l:windows = gettabinfo(tabpagenr())[0].windows
  if s:PopupVisible(l:windows)
    return
  endif
  let l:tiled = filter(copy(l:windows), {_, id -> win_gettype(id) !=# 'popup'})
  if len(filter(copy(l:tiled), {_, id -> !s:Eligible(id)})) > 0
    return
  endif
  let l:axes = s:SplitAxes(winlayout(), l:winid)
  if type(l:axes) != v:t_dict
    return
  endif
  try
    if has_key(l:axes, 'row')
      execute 'vertical resize' max([1, float2nr(round(&columns * s:ratio))])
    endif
    if has_key(l:axes, 'col')
      let l:delta = max([1, float2nr(round(s:ColumnRows(l:tiled) * s:ratio))]) - winheight(0)
      execute 'resize' (l:delta >= 0 ? '+' : '') . l:delta
    endif
  catch /^Vim\%((\a\+)\)\=:E\%(11\|523\|565\):/
  endtry
endfunction

function! s:Request() abort
  let s:pending = 1
  call timer_start(0, {-> s:Apply()})
endfunction

augroup GoldenRatio
  autocmd!
  autocmd WinEnter,VimResized * call s:Request()
  autocmd SafeState * if s:pending | call s:Request() | endif
augroup END
