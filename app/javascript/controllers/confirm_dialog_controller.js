import { Controller } from "@hotwired/stimulus"

// 削除などの前に出す、確認の画面の開け閉め
export default class extends Controller {
  static targets = ["dialog"]

  open() {
    this.dialogTarget.showModal()
  }

  close() {
    this.dialogTarget.close()
  }
}
