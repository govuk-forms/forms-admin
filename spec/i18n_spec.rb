# frozen_string_literal: true

require "rails_helper"

require "i18n/tasks"

RSpec.describe I18n do
  let(:i18n) { I18n::Tasks::BaseTask.new }
  let(:missing_keys) { i18n.missing_keys }
  let(:unused_keys) { i18n.unused_keys }
  let(:inconsistent_interpolations) { i18n.inconsistent_interpolations }

  it "does not have missing keys" do
    expect(missing_keys).to be_empty,
                            "Missing #{missing_keys.leaves.count} i18n keys, run `i18n-tasks missing' to show them"
  end

  it "does not have unused keys" do
    expect(unused_keys).to be_empty,
                           "#{unused_keys.leaves.count} unused i18n keys, run `i18n-tasks unused' to show them"
  end

  it "files are normalized" do
    non_normalized = i18n.non_normalized_paths
    error_message = "The following files need to be normalized:\n" \
                    "#{non_normalized.map { |path| "  #{path}" }.join("\n")}\n" \
                    "Please run `i18n-tasks normalize' to fix"
    expect(non_normalized).to be_empty, error_message
  end

  it "does not have inconsistent interpolations" do
    error_message = "#{inconsistent_interpolations.leaves.count} i18n keys have inconsistent interpolations.\n" \
                    "Run `i18n-tasks check-consistent-interpolations' to show them"
    expect(inconsistent_interpolations).to be_empty, error_message
  end

  describe "groups.feature_flags.flags" do
    if Group.feature_flag_attributes.empty? && !described_class.exists?("groups.feature_flags.flags")
      skip "no group feature flags are configured"
    end

    let(:group_feature_flag_keys) do
      described_class.t("groups.feature_flags.flags", default: {}).keys.map(&:to_s)
    end

    it "has a key for each group feature flag" do
      expect(group_feature_flag_keys).to match_array Group.feature_flag_attributes
    end
  end

  describe "organisations.feature_flags.flags" do
    if Organisation.feature_flag_attributes.empty? && !described_class.exists?("groups.feature_flags.flags")
      skip "no organisation feature flags are configured"
    end

    let(:organisation_feature_flag_keys) do
      described_class.t("organisations.feature_flags.flags", default: {}).keys.map(&:to_s)
    end

    it "has a key for each organisation feature flag" do
      expect(organisation_feature_flag_keys).to match_array Organisation.feature_flag_attributes
    end
  end
end
