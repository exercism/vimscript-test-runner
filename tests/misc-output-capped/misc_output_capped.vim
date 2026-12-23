scriptencoding utf-8

function! Identity(value) abort
  echomsg repeat('é', 501)
  return a:value
endfunction
