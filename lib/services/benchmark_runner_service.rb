require_relative '../../config'
require_relative 'results_display_service'
require_relative 'results_service'
require_relative 'format_name_service'
require_relative 'rubocop_evaluation_service'
require_relative '../benchmark_types/benchmark_type_factory'
require 'json'
require 'rubocop'

class BenchmarkRunnerService
  extend FormatNameService
  include FormatNameService

  # Type-specific iteration configuration
  ITERATION_CONFIG = {
    performance: 5,        # Multiple iterations for statistical accuracy
    program_fixer: 1       # Single iteration for deterministic tests
  }.freeze

  def self.run_all
    Config.benchmarks.each do |benchmark_id|
      puts "\nRunning #{format_name(benchmark_id)}..."
      selector = ImplementationSelectorService.new(Config.implementations_dir(benchmark_id))
      implementations = selector.list_all
      new(benchmark_id, implementations).run
    end
  end

  # display_results: false skips printing the full rankings table, which lists every implementation.
  def initialize(benchmark_id, implementations, display_results: true)
    @benchmark_id = benchmark_id
    @benchmark_type = BenchmarkTypes::BenchmarkTypeFactory.benchmark_type_for(benchmark_id)
    @implementations = implementations
    @display_results = display_results
  end

  # Returns { implementation_name => succeeded }.
  def run
    puts "\nRunning benchmarks in random order..."
    outcomes = @implementations.shuffle.to_h do |implementation|
      [implementation[:name], run_implementation_iterations(implementation)]
    end
    succeeded = outcomes.values.count(true)
    puts "\nBenchmark run complete: #{succeeded} succeeded, #{outcomes.size - succeeded} failed."

    # For program_fixer benchmarks, display results only once at the end
    ResultsDisplayService.display(@benchmark_id) if @display_results && @benchmark_type == :program_fixer
    outcomes
  end

  private

  def run_implementation_iterations(implementation)
    num_iterations = ITERATION_CONFIG[@benchmark_type] || 1

    puts "\nRunning benchmark with implementation: #{implementation[:name]}"
    puts "Running #{num_iterations} iteration#{'s' if num_iterations > 1} (#{@benchmark_type} type)..."

    results = []
    num_iterations.times do |i|
      print "Iteration #{i + 1}/#{num_iterations}: "
      results << run_in_subprocess(implementation)
    end

    best_result = select_best_result(results)
    rubocop_offenses_count = RubocopEvaluationService.count_offenses(implementation[:file])

    save_and_display_results(implementation, best_result, rubocop_offenses_count)
    successful_result?(implementation, best_result)
  rescue StandardError => e
    puts "\nFailed benchmark for #{implementation[:name]}: #{e.class}: #{e.message}"
    false
  end

  def run_in_subprocess(implementation)
    read, write = IO.pipe
    pid = fork do
      read.close

      # Preserve bundler environment in subprocess
      require 'bundler/setup'
      Bundler.require

      result = safe_run_single_benchmark(implementation)
      write.write(result.to_json)
      write.close
      exit!(0)
    end

    write.close
    result_data = JSON.parse(read.read, symbolize_names: true)
    read.close
    Process.wait(pid)

    execution_time = result_data[:execution_time] || result_data[:primary_metric] || 0
    puts "Execution time: #{execution_time} seconds" if @benchmark_type == :performance
    result_data
  end

  def safe_run_single_benchmark(implementation)
    run_single_benchmark(implementation)
  rescue StandardError => e
    {
      error_class: e.class.name,
      error_message: e.message,
      execution_time: nil,
      primary_metric: 0,
      success_rate: 0
    }
  end

  def failed_result?(result)
    result.is_a?(Hash) && result[:error_class]
  end

  def successful_result?(implementation, result)
    return true unless failed_result?(result)

    puts "\nBenchmark returned failure for #{implementation[:name]}: " \
         "#{result[:error_class]}: #{result[:error_message]}"
    false
  end

  def run_single_benchmark(implementation)
    benchmark_file = Config.benchmark_file(@benchmark_id)
    require_relative File.join(Config.root_path, benchmark_file)
    implementation_path = File.join(Config.root_path, implementation[:file])

    benchmark_type_class = BenchmarkTypes::BenchmarkTypeFactory.create_benchmark(@benchmark_id)
    benchmark_config = Config.benchmark_config(@benchmark_id)
    concrete_benchmark_class = Object.const_get(benchmark_config[:class_name])

    raw_result = concrete_benchmark_class.run(implementation_path)

    # puts "Raw result: #{raw_result.inspect}"

    benchmark_type_class.evaluate_result(raw_result)
  end

  def select_best_result(results)
    case @benchmark_type
    when :performance
      select_best_performance_result(results)
    when :program_fixer
      select_best_program_fixer_result(results)
    else
      select_best_default_result(results)
    end
  end

  def select_best_performance_result(results)
    results.min_by { |result| result[:execution_time] || Float::INFINITY }
  end

  def select_best_program_fixer_result(results)
    results.max_by do |result|
      [result[:success_rate] || 0, -(result[:execution_time] || Float::INFINITY)]
    end
  end

  def select_best_default_result(results)
    results.max_by { |result| result[:primary_metric] || 0 }
  end

  def save_and_display_results(implementation, result, rubocop_offenses_count)
    results_service = ResultsService.new(@benchmark_id)
    results_service.add_result(
      implementation[:name],
      result,
      rubocop_offenses_count,
      implementation[:metadata]
    )

    # Only display results immediately for performance benchmarks
    # Program fixer benchmarks display once at the end
    return unless @display_results && @benchmark_type == :performance

    ResultsDisplayService.display(@benchmark_id)
  end
end
