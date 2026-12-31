# 发布 flutter_magic_indicator

## 日常检查和演练

推送分支或提交 PR 后，CI 会运行 `dart tool/check.dart`，检查格式、静态分析、组件测试和示例测试。评分任务会在 Actions 摘要中显示 pana 报告，扣分会阻止发布。

推送到 `main` 会自动演练。也可以在 [CI and release](https://github.com/TooWhiteT/flutter_magic_indicator/actions/workflows/publish.yml) 中选择 **Run workflow**。手动运行只会生成 Release 说明预览、检查并验证包归档。演练不会上传到 pub.dev，也不会创建 GitHub Release。

## 正式发布前

- 在 [pub.dev 管理页](https://pub.dev/packages/flutter_magic_indicator/admin) 的 Automated publishing 中绑定 `TooWhiteT/flutter_magic_indicator`，标签规则填 `{{version}}`，Environment 留空。GitHub Actions 使用 OIDC，无需保存个人令牌。
- 在 [仓库规则](https://github.com/TooWhiteT/flutter_magic_indicator/settings/rules) 中限制版本标签的创建、修改和删除权限。能推送匹配标签的成员可能触发正式发布。
- 更新根目录 `pubspec.yaml` 的 `version`，并在 `CHANGELOG.md` 新增对应的二级标题，例如 `## 1.0.1`。该段落中的中英文说明会一起进入 GitHub Release。
- 将修改合入 `main`，确认该提交的检查、评分和演练全部通过。

## 触发正式发布

仅在决定正式发布时执行以下命令。以 `1.0.1` 为例，在通过演练的提交上创建并推送同名标签。

```sh
git tag -a 1.0.1 -m "Release 1.0.1"
git push origin refs/tags/1.0.1
```

新建的标签必须是纯数字三段版本号，并与 `pubspec.yaml` 完全一致。工作流重新检查后发布到 pub.dev，成功后才创建 GitHub Release。如仅 GitHub Release 失败，在原运行中选择 **Re-run failed jobs**，避免重复上传已发布的版本。
