#!/bin/sh

test_run() (
	test_output_file=$1
	shift
	"$@" > "$test_output_file" 2>&1
)
