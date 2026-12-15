if !has('timers') || !exists('*win_gettype')
  finish
endif

let s:ratio = 0.618
let s:flag = expand('~/.config/rex/golden_ratio.disabled')
let s:excluded_filetypes = ['fugitive', 'qf', 'help', 'oil', 'fzf']
let s:eligible_buftypes = ['', 'terminal']
let s:timer = get(s:, 'timer', -1)

function! s:Eligible(winid) abort
  if win_gettype(a:winid) !=# ''
    return 0
  endif
  let l:buf = winbufnr(a:winid)
  return index(s:eligible_buftypes, getbufvar(l:buf, '&buftype')) >= 0
        \ && index(s:excluded_filetypes, getbufvar(l:buf, '&filetype')) < 0
endfunction

function! s:Overlaps(start, size, other_start, other_size) abort
  return a:start < a:other_start + a:other_size && a:other_start < a:start + a:size
endfunction

function! s:TouchesExcluded(winid, axis) abort
  let [l:row, l:col] = win_screenpos(a:winid)
  for l:other in gettabinfo(tabpagenr())[0].windows
    if l:other == a:winid || win_gettype(l:other) ==# 'popup' || s:Eligible(l:other)
      continue
    endif
    let [l:other_row, l:other_col] = win_screenpos(l:other)
    if a:axis ==# 'height'
          \ && s:Overlaps(l:col, winwidth(a:winid), l:other_col, winwidth(l:other))
      return 1
    endif
    if a:axis ==# 'width'
          \ && s:Overlaps(l:row, winheight(a:winid), l:other_row, winheight(l:other))
      return 1
    endif
  endfor
  return 0
endfunction

function! s:Apply() abort
  let s:timer = -1
  let l:winid = win_getid()
  if filereadable(s:flag) || !s:Eligible(l:winid)
    return
  endif
  try
    if (winnr('h') != winnr() || winnr('l') != winnr())
          \ && !s:TouchesExcluded(l:winid, 'width')
      execute 'vertical resize' max([1, float2nr(&columns * s:ratio)])
    endif
    if (winnr('k') != winnr() || winnr('j') != winnr())
          \ && !s:TouchesExcluded(l:winid, 'height')
      execute 'resize' max([1, float2nr((&lines - &cmdheight) * s:ratio)])
    endif
  catch /^Vim\%((\a\+)\)\=:E\%(11\|523\|565\):/
  endtry
endfunction

function! s:Schedule() abort
  if s:timer != -1
    call timer_stop(s:timer)
  endif
  let s:timer = timer_start(0, {-> s:Apply()})
endfunction

augroup GoldenRatio
  autocmd!
  autocmd WinEnter,VimResized * call s:Schedule()
augroup END
