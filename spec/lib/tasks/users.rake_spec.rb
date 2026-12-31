require "rails_helper"

RSpec.describe "users.rake", type: :task do
  describe "users:delete_user_dry_run" do
    subject(:task) do
      Rake::Task["users:delete_user_dry_run"]
    end

    let!(:user_to_delete) { create(:user) }

    context "when a user ID is provided" do
      it "does not delete the user" do
        expect {
          task.invoke(user_to_delete.id)

          user_to_delete.reload
        }.not_to raise_error
      end

      it "logs the deletion and the rollback" do
        expect(Rails.logger).to receive(:info).with("Deleted user: #{user_to_delete.id}")
        expect(Rails.logger).to receive(:info).with("users:delete_user_dry_run: rollback deletion of user #{user_to_delete.id}")
        task.invoke(user_to_delete.id)
      end
    end

    context "when a user ID is not provided" do
      it "aborts with a usage message" do
        expect {
          task.invoke
        }.to raise_error(SystemExit)
        .and output("usage: rake delete_user_dry_run[<user_id>]\n").to_stderr
      end
    end
  end

  describe "users:delete_user" do
    subject(:task) do
      Rake::Task["users:delete_user"]
    end

    let!(:user_to_delete) { create(:user) }

    context "when a user ID is provided" do
      it "deletes the user" do
        expect {
          task.invoke(user_to_delete.id)

          user_to_delete.reload
        }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it "logs the deletion" do
        expect(Rails.logger).to receive(:info).with("Deleted user: #{user_to_delete.id}")
        task.invoke(user_to_delete.id)
      end
    end

    context "when a user ID is not provided" do
      it "aborts with a usage message" do
        expect {
          task.invoke
        }.to raise_error(SystemExit)
        .and output("usage: rake delete_user[<user_id>]\n").to_stderr
      end
    end
  end

  describe "users:grant_webhook_signing_secret_access" do
    subject(:task) do
      Rake::Task["users:grant_webhook_signing_secret_access"]
    end

    let!(:user) { create(:user, email: "user@example.gov.uk") }

    context "when the email matches a user" do
      it "gives the user permission to view webhook signing secrets" do
        expect {
          task.invoke("user@example.gov.uk")
        }.to change { user.reload.can_view_webhook_signing_secrets }.from(false).to(true)
      end

      it "logs the change" do
        expect(Rails.logger).to receive(:info).with("Granted webhook signing secret access to user #{user.id}")
        task.invoke("user@example.gov.uk")
      end
    end

    context "when the email has different capitalisation to the user's email" do
      it "gives the user permission to view webhook signing secrets" do
        expect {
          task.invoke("User@Example.gov.uk")
        }.to change { user.reload.can_view_webhook_signing_secrets }.from(false).to(true)
      end
    end

    context "when the email does not match a user" do
      it "aborts with an error message" do
        expect {
          task.invoke("someone-else@example.gov.uk")
        }.to raise_error(SystemExit)
        .and output("No user found with email someone-else@example.gov.uk\n").to_stderr
      end
    end

    context "when an email is not provided" do
      it "aborts with a usage message" do
        expect {
          task.invoke
        }.to raise_error(SystemExit)
        .and output("usage: rake users:grant_webhook_signing_secret_access[<email>]\n").to_stderr
      end
    end
  end

  describe "users:revoke_webhook_signing_secret_access" do
    subject(:task) do
      Rake::Task["users:revoke_webhook_signing_secret_access"]
    end

    let!(:user) { create(:user, :can_view_webhook_signing_secrets, email: "user@example.gov.uk") }

    context "when the email matches a user" do
      it "removes the user's permission to view webhook signing secrets" do
        expect {
          task.invoke("user@example.gov.uk")
        }.to change { user.reload.can_view_webhook_signing_secrets }.from(true).to(false)
      end

      it "logs the change" do
        expect(Rails.logger).to receive(:info).with("Revoked webhook signing secret access from user #{user.id}")
        task.invoke("user@example.gov.uk")
      end
    end

    context "when the email does not match a user" do
      it "aborts with an error message" do
        expect {
          task.invoke("someone-else@example.gov.uk")
        }.to raise_error(SystemExit)
        .and output("No user found with email someone-else@example.gov.uk\n").to_stderr
      end
    end

    context "when an email is not provided" do
      it "aborts with a usage message" do
        expect {
          task.invoke
        }.to raise_error(SystemExit)
        .and output("usage: rake users:revoke_webhook_signing_secret_access[<email>]\n").to_stderr
      end
    end
  end
end
