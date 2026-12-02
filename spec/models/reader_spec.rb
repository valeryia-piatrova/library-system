require "rails_helper"

RSpec.describe Reader do
  let(:reader) { Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test") }

  it "stores and looks up emails in lowercase" do
    reader.update!(email: " Ada@Example.TEST ")

    expect(reader.email).to eq("ada@example.test")
    expect(Reader.find_by(email: "ADA@example.test")).to eq(reader)
    expect { Reader.create!(card_number: 654_322, name: "Twin", email: "ADA@EXAMPLE.TEST") }.to raise_error(ActiveRecord::RecordInvalid)
  end

end
