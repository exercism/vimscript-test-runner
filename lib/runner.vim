" Orchestrates a Vader run and writes Exercism test-runner JSON.
set nocompatible

let s:arguments = v:argv[index(v:argv, '--') + 1 :]
let s:solution_file = s:arguments[0]
let s:test_file = s:arguments[1]
let s:results_file = s:arguments[2]
let s:input_dir = s:arguments[3]
let s:vader_path = s:arguments[4]
let s:runner_dir = expand('<sfile>:p:h')

function! s:run() abort
  try
    if !filereadable(s:solution_file)
      call s:error('Solution file not found: '.s:solution_file)
      return
    endif
    if !filereadable(s:test_file)
      call s:error('Test file not found: '.s:test_file)
      return
    endif
    if !isdirectory(s:vader_path)
      call s:error('Vader test framework is not installed.')
      return
    endif

    execute 'set runtimepath^='.fnameescape(s:vader_path)
    runtime plugin/vader.vim

    execute 'source '.fnameescape(s:solution_file)
    try
      let cases = vader#parser#parse(s:test_file, 1, 0)
    catch
      call s:error('Vader test file syntax error.')
      return
    endtry

    runtime autoload/vader/window.vim
    execute 'source '.fnameescape(s:runner_dir.'/autoload/vader/window.vim')
    execute 'silent Vader '.fnameescape(s:test_file)
    let report = split(get(g:, 'vader_report', ''), "\n")
    let errors_by_line = {}
    for vader_error in get(g:, 'vader_errors', [])
      let errors_by_line[string(vader_error.lnum)] = vader_error
    endfor

    let tests = []
    let all_errors = 1
    let failed = 0
    let task_marker = '\v\C^\[task:(\d+)\]\s'
    for case in cases
      let test = {
            \ 'name': get(case.comment, 'execute', ''),
            \ 'status': 'pass',
            \ 'test_code': join(case.execute, "\n"),
            \ }
      let task = matchlist(test.name, task_marker)
      if !empty(task)
        let test.name = strpart(test.name, strlen(task[0]))
        let test.task_id = str2nr(task[1])
      endif
      let output = g:user_output_per_test[len(tests)]
      if !empty(output)
        let test.output = output
      endif
      let vader_error = get(errors_by_line, string(case.lnum), {})
      if !empty(vader_error)
        let message = s:failure_message(vader_error, report)
        let test.status = s:failure_status(message)
        let test.message = s:clean_message(message)
      endif
      let all_errors = all_errors && test.status ==# 'error'
      let failed = failed || test.status !=# 'pass'
      call add(tests, test)
    endfor

    if empty(tests)
      call s:error('No Vader test cases were executed.')
    elseif all_errors
      call s:error(get(tests[0], 'message', 'All Vader test cases errored.'))
    else
      call s:write({
            \ 'status': failed ? 'fail' : 'pass',
            \ 'message': v:null,
            \ 'tests': tests,
            \ })
    endif
  catch
    call s:error(v:exception)
  endtry
endfunction

function! s:write(document) abort
  let a:document.features = {'tests': ['results_per_test', 'task_ids']}
  call writefile([json_encode(a:document)], s:results_file)
endfunction

function! s:clean_message(message) abort
  if !empty(s:input_dir)
    return substitute(a:message, '\V'.escape(s:input_dir, '\\').'\m', '<solution-dir>', 'g')
  endif
  return a:message
endfunction

function! s:error(message) abort
  let message = s:clean_message(a:message)
  let length = min([strlen(message), 65535])
  let message = strcharpart(message, 0, charidx(message, length, 1))
  call s:write({
        \ 'status': 'error',
        \ 'message': message,
        \ 'tests': [],
        \ })
endfunction

function! s:failure_message(vader_error, report) abort
  let report_line = matchstr(get(a:vader_error, 'text', ''), '\d\+\ze)$')
  if !empty(report_line) && report_line >= 1 && report_line <= len(a:report)
    let message = a:report[report_line - 1]
    return substitute(message, '^\s*(\d\+/\d\+) \[[^]]*\] (X) ', '', '')
  endif
  return get(a:vader_error, 'text', 'Test failed.')
endfunction

function! s:failure_status(message) abort
  return a:message =~# '^Vim\%(([^)]*)\)\?:' ? 'error' : 'fail'
endfunction

call s:run()
qa!
