package net.laprun.sustainability.powermetrics.analyzer;

import java.io.File;

import io.quarkus.logging.Log;
import net.laprun.sustainability.power.SensorUnit;
import net.laprun.sustainability.power.analysis.total.TotalSyntheticComponent;
import net.laprun.sustainability.power.sensors.macos.powermetrics.FileMacOSPowermetricsSensor;
import picocli.CommandLine;

@CommandLine.Command
public class PowermetricsAnalyzer implements Runnable {

    @CommandLine.Option(names = { "-p",
            "--pid" }, required = true, description = "Process id for which power consumption is wanted")
    String name;

    @CommandLine.Option(names = { "-f",
            "--file" }, required = true, description = "powermetrics output file to extract data from")
    String fileName;

    @Override
    public void run() {
        final var output = new File(fileName);
        final var sensor = new FileMacOSPowermetricsSensor(output);
        final var pid = Long.parseLong(name);
        sensor.stop();
        // first read metadata
        final var metadata = sensor.metadata();
        Log.infof("Metadata:\n%s", metadata);
        // register pid
        final var registeredPID = sensor.register(pid);
        // re-open output file to read process info
        final var measure = sensor.update(0L);
        final var power = new TotalSyntheticComponent(metadata, SensorUnit.W, 0, 1, 2)
                .asMeasure(measure.getOrDefault(registeredPID).components());

        Log.info("Measured power: " + power);
    }

}
