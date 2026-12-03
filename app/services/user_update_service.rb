class UserUpdateService
  def initialize(user, params)
    @user = user
    @params = params
  end

  def update_user
    updated = @user.update(@params)
    update_user_memberships if updated
    updated
  end

private

  def update_user_memberships
    memberships = Membership.destroy_invalid_organisation_memberships(@user)

    return unless memberships

    Rails.logger.info(
      "Deleted memberships for groups in previous organiation",
      {
        memberships_user_id: @user.id,
        memberships: memberships.map { { group_external_id: it.group.external_id, role: it.role } },
      },
    )

    memberships
  end
end
