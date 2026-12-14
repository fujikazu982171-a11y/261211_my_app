import { Controller } from "@hotwired/stimulus"

// 日付欄の見た目。選んだ日付を「年/月/日」の文字で見せる
export default class extends Controller {
  static targets = ["input", "text"]
  static values = { placeholder: String }

  connect() {
    this.show()
  }

  show() {
    this.textTarget.textContent = this.inputTarget.value.replaceAll("-", "/") || this.placeholderValue
  }

  // PC のブラウザは、欄を押しただけではカレンダーが開かないので開く
  openPicker() {
    try {
      this.inputTarget.showPicker()
    } catch {
      // 対応していないブラウザでは、標準の動きにまかせる
    }
  }
}
