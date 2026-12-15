if !has('timers') || !exists('*win_gettype') || !exists('*state')
  finish
endif

let s:ratio = 0.618
let s:flag = expand('~/.config/rex/golden_ratio.disabled')
let s:excluded_filetypes = ['fugitive', 'qf', 'help', 'oil', 'fzf']
let s:retries = 20
let s:timer = get(s:, 'timer', -1)

function! s:Eligible(winid) abort
  if win_gettype(a:winid) !=# ''
    return 0
  endif
  let l:buf = winbufnr(a:winid)
  return getbufvar(l:buf, '&buftype') ==# ''
        \ && bufname(l:buf) !~# '^oil://'
        \ && index(s:excluded_filetypes, getbufvar(l:buf, '&filetype')) < 0
endfunction

function! s:Tiled() abort
  return filter(gettabinfo(tabpagenr())[0].windows, {_, id -> win_gettype(id) !=# 'popup'})
endfunction

function! s:SliceTotal(winid, axis) abort
  let [l:row, l:col] = win_screenpos(a:winid)
  let l:total = 0
  for l:id in s:Tiled()
    let [l:r, l:c] = win_screenpos(l:id)
    if a:axis ==# 'width' && l:r <= l:row && l:row < l:r + winheight(l:id) + 1
      let l:total += winwidth(l:id)
    elseif a:axis ==# 'height' && l:c <= l:col && l:col < l:c + winwidth(l:id)
      let l:total += winheight(l:id)
    endif
  endfor
  return l:total
endfunction

function! s:ExcludedSizes() abort
  return map(filter(s:Tiled(), {_, id -> !s:Eligible(id)}),
        \ {_, id -> [id, winwidth(id), winheight(id)]})
endfunction

function! s:Resize(winid, axis) abort
  let l:target = max([1, float2nr(s:SliceTotal(a:winid, a:axis) * s:ratio)])
  let l:restore = winrestcmd()
  let l:before = s:ExcludedSizes()
  execute (a:axis ==# 'width' ? 'vertical resize' : 'resize') l:target
  if s:ExcludedSizes() != l:before
    execute l:restore
  endif
endfunction

function! s:Apply(retries) abort
  let s:timer = -1
  if state('x') !=# '' && a:retries > 0
    call s:Schedule(a:retries - 1)
    return
  endif
  let l:winid = win_getid()
  if !empty(getftype(s:flag)) || !s:Eligible(l:winid)
    return
  endif
  try
    if winnr('h') != winnr() || winnr('l') != winnr()
      call s:Resize(l:winid, 'width')
    endif
    if winnr('k') != winnr() || winnr('j') != winnr()
      call s:Resize(l:winid, 'height')
    endif
  catch /^Vim\%((\a\+)\)\=:E\%(11\|523\|565\):/
  endtry
endfunction

function! s:Schedule(...) abort
  if s:timer != -1
    call timer_stop(s:timer)
  endif
  let l:retries = a:0 ? a:1 : s:retries
  let s:timer = timer_start(a:0 ? 10 : 0, {-> s:Apply(l:retries)})
endfunction

augroup GoldenRatio
  autocmd!
  autocmd WinEnter,VimResized * call s:Schedule()
augroup END
