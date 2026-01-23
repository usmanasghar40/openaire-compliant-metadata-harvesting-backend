class RepositoryRecord < ApplicationRecord
  serialize :creators, coder: JSON

  scope :openaire_eligible, lambda {
    where.not(project_identifier: [nil, ""]).or(
      where("lower(coalesce(rights, '') || ' ' || coalesce(license, '')) LIKE ?", "%open%")
    ).or(
      where("lower(coalesce(license, '')) LIKE ?", "%cc-%")
    ).or(
      where("lower(coalesce(license, '')) LIKE ?", "%creativecommons%")
    )
  }

  def creator_list
    Array(creators).reject(&:blank?)
  end

  def openaire_eligible?
    project_identifier.present? || open_access?
  end

  def open_access?
    rights_value = [rights, license].compact.join(" ").downcase
    rights_value.include?("open") || rights_value.include?("cc-") || rights_value.include?("creativecommons")
  end
end
