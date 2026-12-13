class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  # 記録がある利用者は削除できないようにする
  has_many :production_records, dependent: :restrict_with_error

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true
end
