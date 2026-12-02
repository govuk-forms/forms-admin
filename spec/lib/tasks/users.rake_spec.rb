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
end
