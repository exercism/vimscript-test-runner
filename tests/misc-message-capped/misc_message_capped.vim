scriptencoding utf-8

function! Identity(value) abort
  echoerr 'Long message: '.repeat('á', 40000)
endfunction
