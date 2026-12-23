function! Identity(value) abort
  echo 'echo '.a:value
  echomsg 'echomsg '.a:value
  echon 'echon '.a:value
  return a:value
endfunction
