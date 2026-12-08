require "rails_helper"

RSpec.describe "database seed" do
  it "does not raise an error" do
    expect {
      load "db/seeds.rb"
    }.not_to raise_error
  end

  it "creates test forms" do
    expect {
      load "db/seeds.rb"
    }.to change(Form, :count).from(0).to(10)
  end
end
