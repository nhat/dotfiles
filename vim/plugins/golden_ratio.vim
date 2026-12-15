if !has('nvim-0.10')
  finish
endif

let s:ratio = 0.618
let s:flag = expand('~/.config/rex/golden_ratio.disabled')
let s:excluded_filetypes = ['fugitive', 'qf', 'help', 'oil', 'fzf']
let s:pending = get(s:, 'pending', 0)
let s:steps = 3
let s:step_ms = 20
let s:generation = get(s:, 'generation', 0)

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
    if l:start <= l:col && l:col < l:start + winwidth(l:id)
      let l:rows += winheight(l:id)
    endif
  endfor
  return l:rows
endfunction

function! s:PopupVisible(windows) abort
  return len(filter(copy(a:windows), {_, id -> win_gettype(id) ==# 'popup'
        \ && !get(nvim_win_get_config(id), 'hide', 0)
        \ && nvim_win_get_position(id)[0] < &lines
        \ && nvim_win_get_position(id)[1] < &columns})) > 0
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
  let l:move = {'winid': l:winid}
  if has_key(l:axes, 'row')
    let l:move.width = [winwidth(0), max([1, float2nr(round(&columns * s:ratio))])]
  endif
  if has_key(l:axes, 'col')
    let l:move.height = [winheight(0), max([1, float2nr(round(s:ColumnRows(l:tiled) * s:ratio))])]
  endif
  let s:generation += 1
  call s:Step(s:generation, l:move, exists('g:neovide') ? s:steps : 1)
endfunction

function! s:Size(from_to, step) abort
  let l:t = 1 - pow(1 - a:step / str2float(s:steps), 3)
  return float2nr(round(a:from_to[0] + (a:from_to[1] - a:from_to[0]) * l:t))
endfunction

function! s:Step(generation, move, step) abort
  if a:generation != s:generation || win_id2win(a:move.winid) == 0
    return
  endif
  try
    if has_key(a:move, 'width')
      call win_execute(a:move.winid, 'vertical resize ' . s:Size(a:move.width, a:step))
    endif
    if has_key(a:move, 'height')
      let l:delta = s:Size(a:move.height, a:step) - winheight(a:move.winid)
      call win_execute(a:move.winid, 'resize ' . (l:delta >= 0 ? '+' : '') . l:delta)
    endif
  catch /^Vim\%((\a\+)\)\=:E\%(11\|523\|565\):/
    return
  endtry
  if a:step < s:steps
    call timer_start(s:step_ms, {-> s:Step(a:generation, a:move, a:step + 1)})
  endif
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
