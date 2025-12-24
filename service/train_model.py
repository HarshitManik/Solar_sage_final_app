import os, sys
import tensorflow as tf
from tensorflow.keras import layers, models

if __name__ == "__main__":
    # Paths from args
    data_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "data")
    out_path = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "models", "solar_model.h5")

    print("[INFO] Using dataset directory:", data_dir)

    img_height, img_width = 224, 224
    batch_size = 32

    # Load dataset (expects data/clean/*.png, data/dirty/*.png)
    train_ds = tf.keras.utils.image_dataset_from_directory(
        data_dir,
        labels="inferred",
        label_mode="categorical",
        image_size=(img_height, img_width),
        batch_size=batch_size,
        shuffle=True,
        seed=42
    )

    val_ds = train_ds.take(1)

    # Define model
    model = models.Sequential([
        layers.Rescaling(1./255, input_shape=(img_height, img_width, 3)),
        layers.Conv2D(16, 3, activation="relu"),
        layers.MaxPooling2D(),
        layers.Conv2D(32, 3, activation="relu"),
        layers.MaxPooling2D(),
        layers.Flatten(),
        layers.Dense(64, activation="relu"),
        layers.Dense(2, activation="softmax")  # 2 classes
    ])

    model.compile(optimizer="adam",
                  loss="categorical_crossentropy",
                  metrics=["accuracy"])

    # Train
    model.fit(train_ds, validation_data=val_ds, epochs=1)

    # Save
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    model.save(out_path)
    print("[OK] Saved Keras model to", out_path)
