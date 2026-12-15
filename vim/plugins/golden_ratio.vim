let s:golden_ratio = 0.618
let s:golden_ratio_flag = expand('~/.config/rex/golden_ratio.disabled')
let s:golden_ratio_excluded = ['fugitive', 'qf', 'help', 'oil', 'fzf']

set winheight=3 winminwidth=10 winminheight=3

function! s:GoldenRatio() abort
  if filereadable(s:golden_ratio_flag) || index(s:golden_ratio_excluded, &filetype) >= 0
    set winwidth=20 winheight=3
    return
  endif
  let &winwidth = max([20, float2nr(&columns * s:golden_ratio)])
  let &winheight = max([3, float2nr(&lines * s:golden_ratio)])
endfunction

augroup GoldenRatio
  autocmd!
  execute 'autocmd FileType ' . join(s:golden_ratio_excluded, ',') . ' setlocal winfixwidth winfixheight'
  autocmd WinEnter,VimResized * call s:GoldenRatio()
augroup END
