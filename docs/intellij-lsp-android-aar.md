# intellij-lsp: Android の AAR 依存が未解決になる問題

intellij-lsp.nvim のサーバーで Android のプロジェクトを開くと、AAR 形式の依存 (androidx、Firebase など) のクラスがすべて未解決になる。
原因はサーバーの Gradle インポーターにあり、dotvim の設定やプロジェクトの書き方では直らない。

- 確認した版: intellij-lsp.nvim 187e954、intellij-server 271.2085.0、Neovim 0.13.0 (macOS)
- 現状: ワークアラウンドとして、`intellij-lsp` feature が、下記の init スクリプトを setup 時に `~/.gradle/init.d/` へリンクして回避している (`lua/dotvim/intellij-lsp/android-aar.lua`、`android-aar.init.gradle`)。上流で直ったら、リンクと setup での呼び出しを消す。
- 上流への報告: 見送った。issue草案は以下。
- 別件: `R` クラスの JAR はサーバーが生成せず、ビルド済みのものを参照するだけである。リソースを変えたら `./gradlew :app:processDebugResources` などで作り直す。

## issue の草案

````markdown
Title: Gradle import drops AAR dependencies of Android modules (classes from androidx, Firebase, etc. are unresolved)

### Problem

In an Android application project, every class that comes from an AAR dependency is reported as unresolved
(`Cannot resolve symbol 'graphics' [reference.unresolved]` for `import androidx.core.graphics.ColorUtils;`).
JAR dependencies (e.g. Guava, Jackson) and `android.jar` resolve fine.

Affected examples: `androidx.core`, `androidx.fragment`, `com.jakewharton.timber:timber:5.x`,
`com.android.billingclient:billing`, Firebase, `play-services-*`.

### Root cause

`AndroidSourceSets.resolveToModuleSourceSet` (in `language-server.workspace-import.gradle-plugin.jar`)
collects the compile classpath with:

```kotlin
compileConfiguration.incoming.artifactView {
    lenient = true
    attributes { attribute(ARTIFACT_TYPE_ATTRIBUTE, "jar") }
}.files
```

An AAR has no `jar` artifact variant, so it is silently dropped (no failure, since the view is lenient).
AGP exposes the classes of AARs under `artifactType = "android-classes-jar"` instead.

Resolving `:app:debugCompileClasspath` with `artifactType = "jar"` returns only the JAR dependencies,
which match the libraries of the imported module exactly.
With `artifactType = "android-classes-jar"`, all AAR dependencies are returned as well. Neither reports failures.

### Suggested fix

Request `android-classes-jar` for Android components (this is what AGP itself uses for the compile classpath),
or fall back to it for artifacts that have no `jar` variant.

### Workaround

Registering an identity transform `android-classes-jar` -> `jar` during the import makes the AARs appear.
I put this in `~/.gradle/init.d/` (it is only active when `-Dcom.jetbrains.ls.imports.gradle=true` is passed by the importer):

<details><summary>init script</summary>

```groovy
import org.gradle.api.artifacts.transform.InputArtifact
import org.gradle.api.artifacts.transform.TransformAction
import org.gradle.api.artifacts.transform.TransformOutputs
import org.gradle.api.artifacts.transform.TransformParameters
import org.gradle.api.file.FileSystemLocation
import org.gradle.api.provider.Provider
import static org.gradle.api.artifacts.type.ArtifactTypeDefinition.ARTIFACT_TYPE_ATTRIBUTE

abstract class AndroidClassesJarAsJar implements TransformAction<TransformParameters.None> {
    @InputArtifact
    abstract Provider<FileSystemLocation> getInputArtifact()

    @Override
    void transform(TransformOutputs outputs) {
        outputs.file(inputArtifact)
    }
}

if (gradle.startParameter.systemPropertiesArgs['com.jetbrains.ls.imports.gradle'] == 'true') {
    allprojects {
        ['com.android.application', 'com.android.library'].each { id ->
            pluginManager.withPlugin(id) {
                dependencies.registerTransform(AndroidClassesJarAsJar) {
                    from.attribute(ARTIFACT_TYPE_ATTRIBUTE, 'android-classes-jar')
                    to.attribute(ARTIFACT_TYPE_ATTRIBUTE, 'jar')
                }
            }
        }
    }
}
```

</details>

With this, the AAR dependencies are imported as module libraries (named by their Maven coordinates,
e.g. `Gradle: androidx.core:core:1.15.0`) and the AAR-related errors disappear.

(`-Dcom.jetbrains.ls.imports.gradle.init.scripts=<path>` could not be used for this,
because the importer deletes the given script after each import.)

### Environment

- intellij-lsp.nvim: 187e954
- intellij-server: 271.2085.0
- Neovim: 0.13.0
- macOS
````
