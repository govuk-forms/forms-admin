require "rails_helper"

describe "authentications/sign_in.html.erb" do
  before do
    render template: "authentications/sign_in"
  end

  it "has the correct title" do
    expect(view.content_for(:title)).to have_text(t("page_titles.sign_in"))
  end

  it "has javascript" do
    expect(view.content_for(:body_end)).to have_css("script", visible: :all)
  end

  it "has sign_in form" do
    expect(rendered).to have_css("form[action=\"/auth/#{Settings.auth_provider}\"]")
  end

  it "has sign_in button" do
    expect(rendered).to have_css("[data-module=\"sign-in-button\"]")
  end
end
