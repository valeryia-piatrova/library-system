module ApplicationHelper
  def self.string_to_boolean(value)
    %w[true yes 1].include?(value.to_s.downcase)
  end
end
