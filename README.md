# Robust Digital QRS-Detection Algorithm for Arrhythmia Monitoring

This project implements and refines a **QRS-detection algorithm** for single-lead ECG recordings, based on the work of Ligtenberg and Kunt (1983). The algorithm was tested on multiple ECG databases and improved through refinements to peak localization and classification. Results demonstrate its reliability for detecting QRS complexes even in noisy conditions, making it suitable for arrhythmia monitoring.

---

## 📚 Overview

The QRS detection pipeline consists of **five main stages**:

1. **Noise Filtering**

   * Cascaded moving average filters act as a bandpass filter.
   * Removes baseline drift, powerline interference, and artifacts while preserving QRS complexes.

2. **Differentiator**

   * Enhances the steep slopes of QRS complexes.
   * Suppresses high-frequency noise and emphasizes R-peaks.

3. **Energy Collector**

   * Squares the derivative signal to amplify QRS energy.
   * Applies moving average integration to capture QRS duration (~100–200 ms).

4. **Adaptive Minimum-Distance Classifier**

   * Identifies local maxima in the energy signal.
   * Classifies peaks as **QRS or non-QRS** using adaptive distance measures.

5. **Minimax Search**

   * Refines localization of R-peaks and identifies S-peaks.
   * Searches for zero crossings around detected complexes and selects maximum/minimum peaks.

---

## ⚙️ Methodology

* **Databases Used**:

  * **MIT/BIH Arrhythmia Database** (360 Hz, 48 half-hour two-channel ECG recordings).
  * **Long-Term ST Database** (250 Hz, challenging long-duration ECG signals).

* **Adjustments for Sampling Rate**:

  * Original constants (for 250 Hz) were scaled proportionally to 360 Hz.
  * Examples: `K = 5`, `L = 200`, and energy integration window adjusted.

* **Improvements Introduced**:

  * Refined minimax search: ensures only the highest peak within 100–200 ms window is selected as the R-peak.
  * Enhanced adaptive classifier:

    * Increased weight for true QRS values when updating class mean.
    * Introduced minimum amplitude threshold to filter out noise.

---

## 📊 Results

### Performance Metrics

| Database           | Algorithm | Sensitivity (Se) [%] | Positive Predictivity (P+) [%] |
| ------------------ | --------- | -------------------- | ------------------------------ |
| MIT/BIH Arrhythmia | Basic     | 87.31                | 65.19                          |
|                    | Improved  | 99.49                | 98.58                          |
| Long-Term ST       | Basic     | 77.86                | 63.56                          |
|                    | Improved  | 97.29                | 97.43                          |

---

## 🔎 Discussion

* The **basic algorithm** showed good sensitivity on MIT/BIH but struggled with the noisier Long-Term ST dataset.

* **Refinements** significantly boosted performance on both datasets, especially in reducing false positives.

* Improvements addressed key limitations:

  * Handling noise and variability in ECG signals.
  * Preventing multiple detections within a single QRS complex.

* **Future Directions**:

  * Dynamic threshold and window-size adaptation.
  * Improved preprocessing for baseline wander and powerline noise suppression.

---

## 🏆 Conclusion

The refined QRS-detection algorithm achieved:

* **>99% sensitivity and ~98% precision** on MIT/BIH Arrhythmia.
* **~97% sensitivity and precision** on Long-Term ST.

These results confirm the algorithm’s robustness and reliability for arrhythmia monitoring in diverse ECG signals.

---

## 📂 References

1. A. Ligtenberg and M. Kunt, *A robust-digital QRS-detection algorithm for arrhythmia monitoring*, Computers and Biomedical Research, 16(3), 273–286, 1983. [Link](https://www.sciencedirect.com/science/article/pii/0010480983900277)
2. G. Moody and R. Mark, *The impact of the MIT-BIH Arrhythmia Database*, IEEE Eng. in Medicine & Biology, 20(3), 45–50, 2001.
3. A. Goldberger et al., *Physiobank, Physiotoolkit, and Physionet*, Circulation, 101(23), e215–e220, 2000. [DOI](https://doi.org/10.1161/01.CIR.101.23.e215)
4. F. Jager et al., *Long-Term ST Database*, Medical Biological Engineering Computing, 41(2), 172–183, 2003.

---

## 👤 Author

* **Blaž Grilj**
* BSIP 2024/25, Faculty of Computer and Information Science, University of Ljubljana
* 📧 [bg8634@student.uni-lj.si](mailto:bg8634@student.uni-lj.si)

---
