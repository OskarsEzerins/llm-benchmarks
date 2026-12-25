require_relative 'model_variant_registry'
require_relative 'model_variant_formatting'

module Implementations
  # Looks up OpenRouter models and knows which of them already have implementations.
  class ModelCatalogService
    DEFAULT_EFFORTS = %w[low medium high].freeze
    IMPLEMENTATION_SUFFIX = /_openrouter_\d{2}_\d{4}\z/
    EFFORT_SUFFIX = /_effort_[a-z]+\z/

    class LookupError < StandardError; end

    def self.valid_efforts
      ModelVariantRegistry::AUTO_THINKING_VARIANTS.map { |variant| variant['id'].delete_prefix('effort_') }
    end

    def initialize(benchmark_ids)
      @benchmark_ids = benchmark_ids
    end

    # Newest first, without aliases ("~vendor/model-latest") and ":batch"/":free" duplicates of a listed model.
    def models
      @models ||= begin
        candidates = fetch_chat_models
        ids = candidates.to_set(&:id)
        candidates.reject { |model| model.id.include?(':') && ids.include?(model.id.split(':').first) }
                  .sort_by { |model| -model.created_at.to_i }
      end
    end

    def find(query)
      exact = models.find { |model| model.id == query || model.id.split('/').last == query }
      return exact if exact

      matches = models.select { |model| model.id.include?(query) }
      return matches.first if matches.one?

      raise LookupError, "No OpenRouter model matches '#{query}'." if matches.empty?

      raise LookupError, "'#{query}' is ambiguous, use one of: #{matches.map(&:id).join(', ')}"
    end

    # Models without reasoning support only have the default variant, so efforts do not apply to them.
    def variants(model, efforts)
      entries = ModelVariantRegistry.instance.selection_entries([model])
      return entries if entries.one?

      keys = efforts.map { |effort| effort == 'default' ? effort : "effort_#{effort}" }
      entries.select { |entry| keys.include?(entry['variant_key']) }
    end

    def benchmarked_model?(model)
      @benchmarked_models ||= existing_prefixes.values.reduce(:|).to_set { |prefix| prefix.sub(EFFORT_SUFFIX, '') }
      @benchmarked_models.include?(ModelVariantFormatting.format_model_id_slug(model.id))
    end

    # True when the variant has an implementation, from any month, for every target benchmark.
    def benchmarked_variant?(variant)
      existing_prefixes.values.all? { |prefixes| prefixes.include?(variant['implementation_slug_prefix']) }
    end

    private

    def fetch_chat_models
      RubyLLM.models.refresh!
      RubyLLM.models.chat_models.select { |model| model.id.include?('/') && !model.id.start_with?('~') }
    end

    def existing_prefixes
      @existing_prefixes ||= @benchmark_ids.to_h do |benchmark_id|
        files = Dir.glob("#{Config.implementations_dir(benchmark_id)}/*.rb")
        [benchmark_id, files.to_set { |file| File.basename(file, '.rb').sub(IMPLEMENTATION_SUFFIX, '') }]
      end
    end
  end
end
