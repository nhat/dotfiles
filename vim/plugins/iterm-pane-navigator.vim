" iTerm2 pane navigation, sentinel file + Hammerspoon handoff.
let s:save_cpo = &cpo | set cpo&vim

" ITERM_SESSION_ID format is "wXtXpX:UUID". Extract just the UUID part so
" Hammerspoon can stat /tmp/.vim_iterm_<uuid> directly (no shell glob needed).
let s:iterm_uuid = matchstr($ITERM_SESSION_ID, '[^:]\+$')
if !empty(s:iterm_uuid)
  augroup itermNavigatorSentinel
    autocmd!
    autocmd VimEnter * silent! call writefile([], '/tmp/.vim_iterm_' . s:iterm_uuid)
    autocmd VimLeave * silent! call delete('/tmp/.vim_iterm_' . s:iterm_uuid)
  augroup END
endif

let s:rex_flags = ['--autostart=false', '--timeout', '2s']
let s:helper_script = join([
      \ 'for dir in io.lines() do',
      \ '  if dir:match("^[hjkl]$") then',
      \ '    if not rex.call("client.action", { session_id = rex.session_id,',
      \ '      block_id = rex.block_id, action = "hs_pane_navigate", args = { dir = dir } }) then',
      \ '      rex.stop(1)',
      \ '    end',
      \ '  end',
      \ 'end',
      \ ], "\n")
let s:helper = 0

function! s:HelperExited(...) abort
  let s:helper = 0
endfunction

" One rex process per Neovim reads a direction per line, so an edge hop skips
" CLI startup (~100 ms).
function! s:HelperSend(dir) abort
  if s:helper <= 0
    let s:helper = jobstart(['rex'] + s:rex_flags + ['do', '-b', $REX_BLOCK,
          \ '-e', s:helper_script], {'on_exit': function('s:HelperExited')})
    if s:helper <= 0
      let s:helper = 0
      return 0
    endif
  endif
  try
    return chansend(s:helper, a:dir . "\n") > 0
  catch
    let s:helper = 0
    return 0
  endtry
endfunction

function! s:RexEdge(dir) abort
  if !executable('rex') | return | endif
  if has('nvim') && s:HelperSend(a:dir) | return | endif
  let l:command = ['rex'] + s:rex_flags + ['do', '-b', $REX_BLOCK,
        \ 'hs_pane_navigate', 'dir=' . a:dir]
  if has('nvim')
    call jobstart(l:command)
  elseif exists('*job_start')
    call job_start(l:command)
  endif
endfunction

" Navigate vim splits; at edge write to file so Hammerspoon switches the iTerm2
" pane via pathwatcher (~15ms vs ~80ms for spawning shell+hs+IPC).
" No-op at edges if Hammerspoon is not running; vim split navigation still works.
let s:opposite = {'h': 'l', 'l': 'h', 'j': 'k', 'k': 'j'}
let s:last_hop = {}

function! s:SwitchWindow(dir)
  let l:prev = win_getid()
  let l:hop = s:last_hop
  if get(l:hop, 'to', -1) == l:prev && a:dir ==# s:opposite[l:hop.dir]
        \ && win_id2win(l:hop.from) > 0
    call win_gotoid(l:hop.from)
    let s:last_hop = {'from': l:prev, 'to': l:hop.from, 'dir': a:dir}
    return
  endif
  execute 'wincmd ' . a:dir
  if win_getid() != l:prev
    let s:last_hop = {'from': l:prev, 'to': win_getid(), 'dir': a:dir}
  else
    if !empty($REX_BLOCK) && !exists('g:neovide')
      call s:RexEdge(a:dir)
    else
      silent! call writefile([a:dir], '/tmp/.hs_nav_request')
    endif
  endif
endfunction

" fzf keeps Opt+h/j/k/l; other terminal buffers leave terminal mode and navigate.
function! s:TerminalKey(dir) abort
  if &filetype ==# 'fzf'
    return eval('"\<M-' . a:dir . '>"')
  endif
  return "\<C-\>\<C-n>:call " . expand('<SID>') . "SwitchWindow('" . a:dir . "')"
        \ . " | if &buftype ==# 'terminal' | startinsert | endif\<CR>"
endfunction

" Bound in VimEnter so these load after plugins.
" <M-h/j/k/l> = Opt+h/j/k/l (matches Hammerspoon eventtap modifier).
augroup itermNavigatorKeys
  autocmd!
  autocmd VimEnter * nnoremap <silent> <M-h> :call <SID>SwitchWindow('h')<CR>
  autocmd VimEnter * nnoremap <silent> <M-j> :call <SID>SwitchWindow('j')<CR>
  autocmd VimEnter * nnoremap <silent> <M-k> :call <SID>SwitchWindow('k')<CR>
  autocmd VimEnter * nnoremap <silent> <M-l> :call <SID>SwitchWindow('l')<CR>
  if has('nvim')
    autocmd VimEnter * tnoremap <expr><silent> <M-h> <SID>TerminalKey('h')
    autocmd VimEnter * tnoremap <expr><silent> <M-j> <SID>TerminalKey('j')
    autocmd VimEnter * tnoremap <expr><silent> <M-k> <SID>TerminalKey('k')
    autocmd VimEnter * tnoremap <expr><silent> <M-l> <SID>TerminalKey('l')
  endif
augroup END

let &cpo = s:save_cpo | unlet s:save_cpo
