# Changelog

## 3.1.5

- Add a configurable default library save folder.
- Export PDFs to Android Downloads and add an optional automatic export setting.

## 3.1.4

- Pin the Android release workflow to Java 17 for Gradle compatibility.


## 3.1.3

- Build signed Android APKs on Ubuntu and remove the unsigned iOS IPA build.


## 3.1.2

- Prepare the merged PaperWise release for version 3.1.2.


## 3.1.1

- Make PDF deletion and undo safer, and retain the undo index across restarts.
- Run cache maintenance after the app becomes usable.
- Show truthful indeterminate progress while PDFs merge.
- Avoid disposing a PDF viewer controller before it has initialized.
- Publish three signed Android ABI APKs and one unsigned iOS IPA from the version tag workflow.
