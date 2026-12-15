if !has('timers') || !exists('*win_gettype') || !exists('*state') || !exists('##SafeState')
  finish
endif

let s:ratio = 0.618
let s:flag = expand('~/.config/rex/golden_ratio.disabled')
let s:excluded_filetypes = ['fugitive', 'qf', 'help', 'oil', 'fzf']
let s:pending = get(s:, 'pending', 0)

function! s:Eligible(winid) abort
  let l:buf = winbufnr(a:winid)
  return win_gettype(a:winid) ==# ''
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

function! s:TextRows() abort
  let l:tabline = &showtabline == 2 || (&showtabline == 1 && tabpagenr('$') > 1)
  let l:rows = &lines - &cmdheight - l:tabline - (&laststatus == 3)
  let l:statusline = &laststatus == 2 || (&laststatus == 1 && winnr('$') > 1)
  return float2nr(l:rows * s:ratio) - l:statusline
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
  let l:tiled = filter(gettabinfo(tabpagenr())[0].windows, {_, id -> win_gettype(id) !=# 'popup'})
  if len(filter(copy(l:tiled), {_, id -> !s:Eligible(id)})) > 0
    return
  endif
  let l:axes = s:SplitAxes(winlayout(), l:winid)
  if type(l:axes) != v:t_dict
    return
  endif
  try
    if has_key(l:axes, 'row')
      execute 'vertical resize' max([1, float2nr(&columns * s:ratio)])
    endif
    if has_key(l:axes, 'col')
      execute 'resize' max([1, s:TextRows()])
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
  autocmd SafeState * call s:Apply()
augroup END
