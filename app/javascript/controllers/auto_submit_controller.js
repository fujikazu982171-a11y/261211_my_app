import { Controller } from "@hotwired/stimulus"

// 絞り込みの条件を選んだら、ボタンを押さなくても送信する
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
