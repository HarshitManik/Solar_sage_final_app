import tensorflow as tf
import tf2onnx

# Load trained Keras model
model = tf.keras.models.load_model("my_model.h5")

# Define input shape same as training
spec = (tf.TensorSpec((None, 224, 224, 3), tf.float32, name="input"),)

# Convert to ONNX
onnx_model, _ = tf2onnx.convert.from_keras(model, input_signature=spec, opset=13)

# Save ONNX model
with open("model.onnx", "wb") as f:
    f.write(onnx_model.SerializeToString())

print("✅ Exported model.onnx")
