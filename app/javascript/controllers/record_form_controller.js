import { Controller } from "@hotwired/stimulus"

// 登録画面の動き。ここで出す合計は確認用で、保存する値はサーバーで計算する
export default class extends Controller {
  static targets = ["size", "quantityBox", "gramsBox", "quantity", "grams", "total"]

  connect() {
    this.update()
  }

  // 「−」「＋」ボタン。個数は 1〜999 の範囲にする
  step({ params }) {
    const next = (Number(this.quantityTarget.value) || 0) + params.step
    this.quantityTarget.value = Math.min(999, Math.max(1, next))
    this.update()
  }

  update() {
    const size = this.sizeTargets.find((radio) => radio.checked)
    const fraction = size?.value === "fraction"

    this.quantityBoxTarget.hidden = fraction
    this.gramsBoxTarget.hidden = !fraction

    const grams = fraction
      ? Number(this.gramsTarget.value)
      : Number(size?.dataset.grams) * Number(this.quantityTarget.value)
    this.totalTarget.textContent = (grams || 0).toLocaleString("ja-JP")
  }
}
