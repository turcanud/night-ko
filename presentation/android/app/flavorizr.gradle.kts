import com.android.build.gradle.AppExtension

val android = project.extensions.getByType(AppExtension::class.java)

android.apply {
    flavorDimensions("app")

    productFlavors {
        create("app_dev") {
            dimension = "app"
            applicationId = "app.nightko.dev"
            resValue(type = "string", name = "app_name", value = "Night KO Dev")
        }
        create("app_test") {
            dimension = "app"
            applicationId = "app.nightko.test"
            resValue(type = "string", name = "app_name", value = "Night KO Test")
        }
        create("app_prod") {
            dimension = "app"
            applicationId = "app.nightko"
            versionName = "1.0.0"
            versionCode = 1
            resValue(type = "string", name = "app_name", value = "Night KO")
        }
    }

    buildFeatures.resValues = true
}