require "rails_helper"

RSpec.describe ApplicationHelper do
  describe ".string_to_boolean" do
    it "recognizes common true values without regard to case" do
      expect(%w[true yes 1 TRUE Yes].map { ApplicationHelper.string_to_boolean(it) }).to all(be(true))
    end

    it "returns false for other values" do
      expect(%w[false no 0].map { ApplicationHelper.string_to_boolean(it) }).to all(be(false))
    end
  end
end
