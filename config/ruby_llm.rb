require 'ruby_llm'

RubyLLM.configure do |config|
  config.openrouter_api_key = ENV.fetch("OPENROUTER_API_KEY", nil)
  # High-effort generations can take minutes, and every timed-out request is retried and may be billed again.
  config.request_timeout = 900
end
