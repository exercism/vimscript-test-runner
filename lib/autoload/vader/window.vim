let s:output_limit = 500
let s:truncation_notice = "\nOutput was truncated. Please limit to ".s:output_limit." characters."
let s:truncated_text_length = s:output_limit - strchars(s:truncation_notice)
let g:user_output_per_test = []

" Wrap Vader's window functions for per-test Vim message capture.
let s:Prepare = funcref('vader#window#prepare')
let s:Execute = funcref('vader#window#execute')

" Prepare test window to capture Vim messages, one per test run
function! vader#window#prepare(given, type) abort
  call s:Prepare(a:given, a:type)
  call add(g:user_output_per_test, '')
endfunction

" Run Vader test code and collect Vim messages from the current block
function! vader#window#execute(lines, lang_if) abort
  let captured = ''
  try
    redir => captured
    call s:Execute(a:lines, a:lang_if)
  finally
    redir END
    let previous = g:user_output_per_test[-1]
    let prefix_length = empty(previous) && captured[0] ==# "\n"
    let output = previous.strpart(captured, prefix_length)
    if strchars(output) > s:output_limit
      let output = strcharpart(output, 0, s:truncated_text_length).s:truncation_notice
    endif
    let g:user_output_per_test[-1] = output
  endtry
endfunction
