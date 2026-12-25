# Entry point for bin/bench.

# Bundler warns about every unrelated global gem with unbuilt extensions, which would bury the output.
verbose = $VERBOSE
$VERBOSE = nil
require 'bundler/setup'
Bundler.require
$VERBOSE = verbose

require 'terminal-table'
require 'dotenv/load'
require 'minitest'
require_relative 'config'
require_relative 'lib/services/bench_cli'

$stdout.sync = true
exit BenchCli.new(ARGV).run
